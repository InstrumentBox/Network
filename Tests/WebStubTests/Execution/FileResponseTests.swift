//
//  FileResponseTests.swift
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

@Suite("File responses")
struct FileResponseTests {
   private let client = StubbedWebClient()

   @Test("A cached file uses the current URL and validates the current Accept header")
   func currentRequest() async throws {
      let chain = await client.stubChain(for: FileRequest.self)
      try await chain.registerResponse(at: #require(Responses.testObject))

      let first = try await client.execute(FileRequest(id: 1, accept: "application/json"))
      let second = try await client.execute(FileRequest(id: 2, accept: "*/*"))
      #expect(first.request.url?.relativeString == "articles/1")
      #expect(second.request.url?.relativeString == "articles/2")
      #expect(second.request.value(forHTTPHeaderField: "Accept") == "*/*")
      #expect(first.body == second.body)

      let mismatch = StatusCodeContentTypeResponseValidatorError.unacceptableContentType(
         expected: "text/plain",
         received: "application/json"
      )
      await #expect(throws: mismatch) {
         _ = try await client.execute(FileRequest(id: 3, accept: "text/plain"))
      }
   }

   @Test("Concurrent use of the same file keeps every request separate")
   func concurrentRequests() async throws {
      let chain = await client.stubChain(for: FileRequest.self)
      try await chain.registerResponse(at: #require(Responses.testObject))
      try await withThrowingTaskGroup(of: Void.self) { group in
         for id in 1...32 {
            group.addTask {
               let request = FileRequest(id: id, accept: "application/json")
               let response = try await client.execute(request)
               #expect(response.request.url?.relativeString == "articles/\(id)")
            }
         }
         try await group.waitForAll()
      }
   }

   @Test("The validator and both converters process file responses")
   func conversions() async throws {
      let chain = await client.stubChain(for: TestObjectRequest.self)
      try await chain.registerResponse(at: #require(Responses.testObject))
      try await chain.registerResponse(at: #require(Responses.apiError))
      try await chain.registerResponse(at: #require(Responses.xml))

      let object = try await client.execute(TestObjectRequest())
      #expect(object == .some)
      await #expect(throws: APIError.testObjectNotFound) {
         _ = try await client.execute(TestObjectRequest())
      }
      let mismatch = StatusCodeContentTypeResponseValidatorError.unacceptableContentType(
         expected: "application/json",
         received: "text/xml"
      )
      await #expect(throws: mismatch) {
         _ = try await client.execute(TestObjectRequest())
      }
   }

   @Test("An entry caches only a successful parse and a new entry reloads the file")
   func reload() async throws {
      let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
      defer { try? FileManager.default.removeItem(at: url) }
      let chain = await client.stubChain(for: FileRequest.self)
      await chain.registerResponse(at: url)
      let request = FileRequest(id: 1, accept: "*/*")

      await #expect(throws: FilenameRequestExecutionError.cannotCreateResponseParser(url)) {
         _ = try await client.execute(request)
      }

      try Data("200\nBroken".utf8).write(to: url)
      do {
         _ = try await client.execute(request)
         Issue.record("Expected the parser to reject a malformed header")
      } catch let error as ResponseFileError {
         #expect(error.url == url)
         #expect(error.line == 2)
         #expect(error.reason == .incorrectHeader("Broken"))
      }

      let bytes = Data([0x00, 0xFF, 0x0A, 0x80])
      try (Data("200\r\n\r\n".utf8) + bytes).write(to: url)
      let first = try await client.execute(request)
      #expect(first.body == bytes)

      try Data("204".utf8).write(to: url)
      let cached = try await client.execute(request)
      #expect(cached.body == bytes)
      await chain.reset()
      await chain.registerResponse(at: url)
      let refreshed = try await client.execute(request)
      #expect(refreshed.statusCode == 204)
      #expect(refreshed.body.isEmpty)
   }
}

@GET<Web::Response, APIError>("articles/:id")
private struct FileRequest {
   @Path let id: Int
   @Header("Accept") let accept: String
}
