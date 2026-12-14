//
//  RequestIntegrationTests.swift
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
import Testing
import Web

@Suite("Requests declared using macros")
struct RequestIntegrationTests {
   private let baseURL = URL(string: "https://service.com/v1/")

   @Test("Builds a request with parameters, headers and a body")
   func buildRequest() throws {
      let post = EditPost(id: 7, postID: 39, query: "new items", token: "abc", body: "Title")
      let request = try post.toURLRequest(with: baseURL)
      #expect(request.httpMethod == "POST")
      let expected = "https://service.com/v1/users/7/posts/39?lang=en&q=new%20items#preview"
      #expect(request.url?.absoluteString == expected)
      #expect(request.value(forHTTPHeaderField: "Accept") == "application/json")
      #expect(request.value(forHTTPHeaderField: "X-Token") == "abc")
      #expect(request.value(forHTTPHeaderField: "Content-Type") == "text/plain")
      #expect(request.httpBody == Data("Title".utf8))
   }

   @Test("Omits nil query items and headers without dropping static values")
   func omitOptionalParameters() throws {
      let post = EditPost(id: 7, postID: 39, query: nil, token: nil, body: "Title")
      let request = try post.toURLRequest(with: baseURL)
      let expected = "https://service.com/v1/users/7/posts/39?lang=en#preview"
      #expect(request.url?.absoluteString == expected)
      #expect(request.value(forHTTPHeaderField: "X-Token") == nil)
      #expect(request.value(forHTTPHeaderField: "Accept") == "application/json")
   }

   @Test("Omits nil values inside query dictionaries and form arrays")
   func encodeOptionalFields() throws {
      let tags: [String?] = ["swift", nil, "red fox"]
      let search = SearchForm(filter: ["min": 2, "max": nil], fields: ["tag": tags])
      let request = try search.toURLRequest(with: baseURL)
      #expect(request.url?.absoluteString == "https://service.com/v1/search?filter%5Bmin%5D=2")
      #expect(request.httpBody == Data("tag%5B%5D=swift&tag%5B%5D=red%20fox".utf8))
   }

   @Test("Reads fields even when their names match generated locals or arguments")
   func resolvePropertyNames() throws {
      let search = Search(path: "docs", query: "swift", baseURL: "origin")
      let request = try search.toURLRequest(with: baseURL)
      #expect(request.url?.absoluteString == "https://service.com/v1/search?path=docs&query=swift")
      #expect(request.value(forHTTPHeaderField: "X-Origin") == "origin")
   }

   @Test("Encodes a path value as one segment and leaves the query and fragment intact")
   func encodePathSegment() throws {
      let request = try Article(slug: "a/b?c#d% e").toURLRequest(with: baseURL)
      let expected = "https://service.com/v1/articles/a%2Fb%3Fc%23d%25%20e?key=:slug#part"
      #expect(request.url?.absoluteString == expected)
   }

   @Test("Preserves interpolated paths and explicit parameter names")
   func resolveExpressions() throws {
      let items = Items(owner: "alex", page: 2, client: "mobile")
      let request = try items.toURLRequest(with: baseURL)
      let expected = "https://service.com/v1/items/current/list?owner_id=alex&page=2"
      #expect(request.url?.absoluteString == expected)
      #expect(request.value(forHTTPHeaderField: "Accept") == "application/json")
      #expect(request.value(forHTTPHeaderField: "X-Client") == "mobile")
   }

   @Test("Preserves names referenced by macro arguments")
   func localNames() throws {
      let request = try NamedParameters(term: "swift", name: "web").toURLRequest(with: baseURL)
      #expect(request.url?.absoluteString == "https://service.com/v1/search?q=swift")
      #expect(request.value(forHTTPHeaderField: "X-Client") == "web")
   }

   @Test("Checks query names that depend on expressions")
   func dynamicQueryName() {
      #expect(throws: RequestParameterError.duplicateQueryItem("owner_id")) {
         try QueryConflict(owner: 7).toURLRequest(with: baseURL)
      }
   }

   @Test("Checks dynamic header names without regard to case")
   func dynamicHeaderName() {
      #expect(throws: RequestParameterError.duplicateHeader("accept")) {
         try HeaderConflict(accept: "text/plain").toURLRequest(with: baseURL)
      }
   }

   @Test("Rejects duplicate dynamic keys before constructing the headers dictionary")
   func dynamicHeaderConflict() {
      #expect(throws: RequestParameterError.duplicateHeader("X-Client")) {
         try DefaultHeaderConflict().toURLRequest(with: baseURL)
      }
   }

   @Test("Combines dynamic keys and literal keys with instance headers")
   func dynamicHeaderValues() throws {
      let request = try ClientInfo(version: "1").toURLRequest(with: baseURL)
      #expect(request.value(forHTTPHeaderField: "X-Client") == "mobile")
      #expect(request.value(forHTTPHeaderField: "Accept") == "text/plain")
      #expect(request.value(forHTTPHeaderField: "X-Version") == "1")
   }

   @Test("Preserves the base URL when the first path value looks like a scheme")
   func relativePath() throws {
      let request = try RelativePath(slug: "scheme:value").toURLRequest(with: baseURL)
      #expect(request.url?.absoluteString == "https://service.com/v1/scheme%3Avalue/items")
   }

   @Test("Encodes an array and decodes a dictionary")
   func convertCollections() throws {
      let counts = Counts(numbers: [1, 2, 3])
      let request = try counts.toURLRequest(with: baseURL)
      #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
      #expect(request.httpBody == Data("[1,2,3]".utf8))

      let body = Data(#"{"count":3}"#.utf8)
      let response = Response(request: request, statusCode: 200, headers: [:], body: body)
      let result = try counts.successObjectResponseConverter.convert(response)
      #expect(result == ["count": 3])
   }

   @Test("Encodes a generic body and returns qualified Foundation::Data unchanged")
   func convertGenericBody() throws {
      let upload = Upload(payload: Envelope(value: 42))
      let request = try upload.toURLRequest(with: baseURL)
      #expect(request.httpBody == Data(#"{"value":42}"#.utf8))

      let bytes = Data([0x00, 0xFF])
      let response = Response(request: request, statusCode: 200, headers: [:], body: bytes)
      let result = try upload.successObjectResponseConverter.convert(response)
      #expect(result == bytes)
   }

   @Test("Omits a nil body and preserves explicitly supplied headers")
   func omitOptionalBody() throws {
      let update = UpdateTitle(contentType: "text/markdown", title: nil)
      let request = try update.toURLRequest(with: baseURL)
      #expect(request.httpBody == nil)
      #expect(request.value(forHTTPHeaderField: "Content-Type") == "text/markdown")
      #expect(request.value(forHTTPHeaderField: "Accept") == "application/json")
   }

   @Test("Uses the Content-Type from @Header when the optional body has a value")
   func explicitContentType() throws {
      let update = UpdateTitle(contentType: "text/markdown", title: "**Title**")
      let request = try update.toURLRequest(with: baseURL)
      #expect(request.value(forHTTPHeaderField: "Content-Type") == "text/markdown")
      #expect(request.httpBody == Data("**Title**".utf8))
   }

   @Test("Uses the Content-Type from @Headers when encoding JSON")
   func sharedContentType() throws {
      let patch = MergePatch(payload: Envelope(value: 42))
      let request = try patch.toURLRequest(with: baseURL)
      let contentType = request.value(forHTTPHeaderField: "Content-Type")
      #expect(contentType == "application/merge-patch+json")
      #expect(request.httpBody == Data(#"{"value":42}"#.utf8))
   }

   @Test("Encodes optional strings as plain text, including empty strings", arguments: [
      "Café", ""
   ])
   func convertOptionalString(_ title: String) throws {
      let update = UpdateTitle(contentType: nil, title: title)
      let request = try update.toURLRequest(with: baseURL)
      #expect(request.httpBody == Data(title.utf8))
      #expect(request.value(forHTTPHeaderField: "Content-Type") == "text/plain")
   }

   @Test("Encodes an optional JSON body only when a value is present")
   func convertOptionalJSON() throws {
      let empty = try OptionalUpload(payload: nil).toURLRequest(with: baseURL)
      #expect(empty.httpBody == nil)
      #expect(empty.value(forHTTPHeaderField: "Content-Type") == nil)

      let upload = OptionalUpload(payload: Envelope(value: 42))
      let request = try upload.toURLRequest(with: baseURL)
      #expect(request.httpBody == Data(#"{"value":42}"#.utf8))
      #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
   }

   @Test("Passes the unwrapped body to a custom converter")
   func convertOptionalData() throws {
      let empty = try OptionalBinaryUpload(bytes: nil).toURLRequest(with: baseURL)
      #expect(empty.httpBody == nil)
      #expect(empty.value(forHTTPHeaderField: "Content-Type") == nil)

      let bytes = Data([0x00, 0xFF])
      let request = try OptionalBinaryUpload(bytes: bytes).toURLRequest(with: baseURL)
      #expect(request.httpBody == bytes)
      #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/octet-stream")
   }

   @Test("Reads a binary number in native byte order and respects an explicit JSON converter")
   func numberResponse() throws {
      let count = ArticleCount()
      let response = Response(
         request: try count.toURLRequest(with: baseURL),
         statusCode: 200,
         headers: [:],
         body: Data([0x31, 0x32])
      )
      let binary = try count.successObjectResponseConverter.convert(response)
      let json = try JSONArticleCount().successObjectResponseConverter.convert(response)
      #expect(binary == UInt16(littleEndian: 0x3231))
      #expect(json == 12)
   }

   @Test("Decodes optional JSON responses", arguments: [
      ("null", nil),
      (#""title""#, "title")
   ])
   func convertOptionalResponse(json: String, expected: String?) throws {
      let title = Title()
      let request = try title.toURLRequest(with: baseURL)
      let body = Data(json.utf8)
      let response = Response(request: request, statusCode: 200, headers: [:], body: body)
      let result = try title.successObjectResponseConverter.convert(response)
      #expect(result == expected)
   }

   @Test("Uses explicitly supplied body and response converters")
   func customizeConverters() throws {
      let upload = BinaryUpload(bytes: Data([0x00, 0xFF]))
      let request = try upload.toURLRequest(with: baseURL)
      #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/octet-stream")
      #expect(request.httpBody == upload.bytes)

      let body = Data([65, 0, 66, 0])
      let response = Response(request: request, statusCode: 200, headers: [:], body: body)
      let result = try upload.successObjectResponseConverter.convert(response)
      #expect(result == "AB")
   }
}

// MARK: - Requests

private struct RequestError: Error, Decodable { }

@POST<String, RequestError>("users/:id/posts/:id2?lang=en#preview")
@Headers(["Accept": "application/json"])
private struct EditPost {
   @Path let id: Int
   @Path("id2") let postID: Int
   @Query("q") let query: String?
   @Header("X-Token") let token: Optional<String>
   @Body let body: String
}

@GET<String, RequestError>("search")
private struct Search {
   @Query let path: String
   @Query let query: String
   @Header("X-Origin") let baseURL: String
}

@POST<Void, RequestError>("search")
private struct SearchForm {
   @Query let filter: [String: Int?]
   @Body(URLEncoderBodyConverter()) let fields: [String: any Sendable]
}

@GET<String, RequestError>("articles/:slug?key=:slug#part")
private struct Article {
   @Path let slug: String
}

private enum Keys {
   static let section = "current"
   static let owner = "owner_id"
   static let client = "X-Client"
   static let headers = ["Accept": "application/json"]
}

@GET<String, RequestError>("items/\(Keys.section)/list")
@Headers(Keys.headers)
private struct Items {
   @Query(Keys.owner) let owner: String
   @Query let page: Int
   @Header(Keys.client) let client: String
}

private let value = "q"
private let path = "X-Client"

@Web::GET<String, RequestError>("search")
private struct NamedParameters {
   @Web::Query(value) let term: String?
   @Web::Header(path) let name: String
}

@GET<String, RequestError>("items?owner_id=1")
private struct QueryConflict {
   @Query(Keys.owner) let owner: Int
}

@GET<String, RequestError>("items")
@Headers(Keys.headers)
private struct HeaderConflict {
   @Header("accept") let accept: String
}

@GET<String, RequestError>("items")
@Headers([Keys.client: "mobile", "X-Client": "desktop"])
private struct DefaultHeaderConflict { }

@GET<String, RequestError>("items")
@Headers([Keys.client: "mobile", "Accept": "text/plain"])
private struct ClientInfo {
   @Header("X-Version") let version: String
}

@GET<String, RequestError>(":slug/items")
private struct RelativePath {
   @Path let slug: String
}

@POST<[String: Int], RequestError>("counts")
private struct Counts {
   @Body let numbers: [Int]
}

private struct Envelope<Value: Encodable & Sendable>: Encodable, Sendable {
   let value: Value
}

@POST<Foundation::Data, RequestError>("upload")
private struct Upload {
   @Body let payload: Envelope<Int>
}

@POST<Void, RequestError>("upload")
private struct OptionalUpload {
   @Body let payload: Swift::Optional<Envelope<Int>>
}

@PATCH<Void, RequestError>("title")
@Headers(["Accept": "application/json"])
private struct UpdateTitle {
   @Header("Content-Type") let contentType: String?
   @Body let title: String?
}

@PATCH<Void, RequestError>("items/42")
@Headers(["content-type": "application/merge-patch+json"])
private struct MergePatch {
   @Body let payload: Envelope<Int>
}

// The generated optional binding must not shadow the converter.
private let body = DataBodyConverter(contentType: "application/octet-stream")

@POST<Void, RequestError>("binary")
private struct OptionalBinaryUpload {
   @Body(body) let bytes: Data?
}

@GET<Swift::UInt16, RequestError>("articles/count")
private struct ArticleCount { }

@GET<UInt16, RequestError>("articles/count")
private struct JSONArticleCount {
   var successObjectResponseConverter: any ResponseConverter<UInt16> {
      JSONDecoderResponseConverter()
   }
}

@GET<String?, RequestError>("title")
private struct Title { }

@POST<String, RequestError>("binary")
private struct BinaryUpload {
   @Body(DataBodyConverter(contentType: "application/octet-stream"))
   let bytes: Data

   var successObjectResponseConverter: any ResponseConverter<String> {
      StringResponseConverter(encoding: .utf16LittleEndian)
   }
}
