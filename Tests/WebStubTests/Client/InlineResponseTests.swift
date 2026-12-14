//
//  InlineResponseTests.swift
//
//  Copyright © 2026 Aleksei Zaikin.
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy
//  of this software and associated documentation files (the "Software"), to deal
//  in the Software without restriction, including without limitation the rights
//  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//  copies of the Software, and to permit persons to whom the Software is
//  furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in
//  all copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NON-INFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
//  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
//  THE SOFTWARE.
//

import Foundation
import NetworkTestUtils
import Testing
import Web
import WebStub

@Suite("Inline stub responses")
struct InlineResponseTests {
   private let client = StubbedWebClient()

   @Test("Preserves status, headers, binary bytes and empty bodies")
   func rawData() async throws {
      let chain = await client.stubChain(for: RawRequest.self)
      let bytes = Data([0x00, 0xFF, 0x0D, 0x0A, 0x01])
      let fields = ["Content-Type": "application/octet-stream", "X-File": "photo"]
      await chain.registerResponse(statusCode: 206, headers: fields, body: bytes)
      await chain.registerResponse(statusCode: 204)

      let partial = try await client.execute(RawRequest())
      #expect(partial.statusCode == 206)
      #expect(partial.headers == fields)
      #expect(partial.body == bytes)

      let empty = try await client.execute(RawRequest())
      #expect(empty.statusCode == 204)
      #expect(empty.body.isEmpty)
   }

   @Test("Encodes JSON and text as the request's response body")
   func jsonAndText() async throws {
      let chain = await client.stubChain(for: RawRequest.self)
      let profile = Profile(name: "Иван")
      await chain.registerResponse(json: profile)
      await chain.registerResponse(text: "Привет")

      let json = try await client.execute(RawRequest())
      #expect(json.statusCode == 200)
      #expect(json.headers["Content-Type"] == "application/json")
      #expect(try JSONDecoder().decode(Profile.self, from: json.body) == profile)

      let text = try await client.execute(RawRequest())
      #expect(text.headers["Content-Type"] == "text/plain")
      #expect(text.body == Data("Привет".utf8))
   }

   @Test("The request's success and error converters handle inline JSON")
   func typedJSON() async throws {
      let chain = await client.stubChain(for: ProfileRequest.self)
      let profile = Profile(name: "Ana")
      let error = ProfileError(message: "Missing profile")
      await chain.registerResponse(json: profile)
      await chain.registerResponse(statusCode: 404, json: error)

      let value = try await client.execute(ProfileRequest(id: 1))
      #expect(value == profile)
      await #expect(throws: error) {
         _ = try await client.execute(ProfileRequest(id: 2))
      }
   }

   @Test("An explicit content type takes precedence and the request validates it")
   func mediaTypeMismatch() async throws {
      let chain = await client.stubChain(for: ProfileRequest.self)
      await chain.registerResponse(
         headers: ["content-type": "text/xml"],
         json: Profile(name: "Ana")
      )
      let mismatch = StatusCodeContentTypeResponseValidatorError.unacceptableContentType(
         expected: "application/json",
         received: "text/xml"
      )
      await #expect(throws: mismatch) {
         _ = try await client.execute(ProfileRequest(id: 1))
      }
   }

   @Test("Prepared responses resolve duplicate content type spellings consistently")
   func contentTypePrecedence() async throws {
      var headers = ["CONTENT-TYPE": "application/json", "content-type": "text/plain"]
      let chain = await client.stubChain(for: RawRequest.self)
      await chain.registerResponse(StubResponse(headers: headers, text: "{}"))
      headers["Content-Type"] = "text/xml"
      await chain.registerResponse(StubResponse(headers: headers, text: "<item/>"))

      let first = try await client.execute(RawRequest())
      let second = try await client.execute(RawRequest())
      #expect(first.headers == ["Content-Type": "application/json"])
      #expect(second.headers == ["Content-Type": "text/xml"])
   }

   @Test("A registered transport error consumes its assigned uses before success")
   func transportFailure() async throws {
      let chain = await client.stubChain(for: ProfileRequest.self)
      await chain.registerError(URLError(.timedOut), usageCount: 2)
      let profile = Profile(name: "Ana")
      await chain.registerResponse(json: profile)

      for _ in 0..<2 {
         await #expect(throws: URLError(.timedOut)) {
            _ = try await client.execute(ProfileRequest(id: 1))
         }
      }
      let result = try await client.execute(ProfileRequest(id: 1))
      #expect(result == profile)
   }

   @Test("JSON encoding failures propagate to the caller and consume one use")
   func invalidJSON() async throws {
      let chain = await client.stubChain(for: RawRequest.self)
      await chain.registerResponse(json: Double.nan)
      await chain.registerResponse(statusCode: 204)
      await #expect(throws: EncodingError.self) {
         _ = try await client.execute(RawRequest())
      }
      let next = try await client.execute(RawRequest())
      #expect(next.statusCode == 204)
   }

   @Test("A typed handler can read properties of the original request")
   func typedHandler() async throws {
      let chain = await client.stubChain(for: ProfileRequest.self)
      await chain.registerResponse { (request: ProfileRequest) in
         try StubResponse(json: Profile(name: "Profile \(request.id)"))
      }

      let first = try await client.execute(ProfileRequest(id: 23))
      let second = try await client.execute(ProfileRequest(id: 72))
      #expect(first.name == "Profile 23")
      #expect(second.name == "Profile 72")
   }

   @Test("A handler for a different request type reports both types")
   func mismatchedHandler() async {
      let chain = await client.stubChain(for: RawRequest.self)
      await chain.registerResponse { (request: ProfileRequest) in
         StubResponse(text: "Profile \(request.id)")
      }

      let error = StubChainError.requestTypeMismatch(
         expected: "\(ProfileRequest.self)",
         received: "\(RawRequest.self)"
      )
      await #expect(throws: error) {
         _ = try await client.execute(RawRequest())
      }
   }

   @Test("A dynamic response sees the current URL and headers on every call")
   func dynamicResponse() async throws {
      let chain = await client.stubChain(for: ProfileRequest.self)
      await chain.registerResponse { (request: URLRequest) in
         await Task.yield()
         let mediaType = request.value(forHTTPHeaderField: "Accept") ?? ""
         let path = request.url?.relativeString ?? ""
         return try StubResponse(json: Profile(name: "\(mediaType) \(path)"))
      }

      for id in [1, 2] {
         let value = try await client.execute(ProfileRequest(id: id))
         #expect(value.name == "application/json profiles/\(id)")
      }
   }

   @Test("A throwing handler consumes its entry and propagates the original error")
   func throwingHandler() async throws {
      let chain = await client.stubChain(for: RawRequest.self)
      await chain.registerResponse { (_: URLRequest) in
         throw URLError(.networkConnectionLost)
      }
      await chain.registerResponse { (_: URLRequest) in StubResponse(text: "Recovered") }

      await #expect(throws: URLError(.networkConnectionLost)) {
         _ = try await client.execute(RawRequest())
      }
      let result = try await client.execute(RawRequest())
      #expect(result.body == Data("Recovered".utf8))
   }
}

@GET<Web::Response, APIError>("raw")
private struct RawRequest { }

private struct Profile: Codable, Equatable, Sendable {
   let name: String
}

private struct ProfileError: Error, Codable, Equatable {
   let message: String
}

@GET<Profile, ProfileError>("profiles/:id")
@Headers(["Accept": "application/json"])
private struct ProfileRequest {
   @Path let id: Int
}
