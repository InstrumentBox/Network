//
//  ResponseParserTests.swift
//
//  Copyright © 2022 Aleksei Zaikin.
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

@testable
import WebStub

import Foundation
import Testing

@Suite("Response parser")
struct ResponseParserTests {
   private let source = URL(fileURLWithPath: "/fixtures/Article.response")
   private let expectedHeaders = [
      "Content-Type": "application/json; charset=utf-8",
      "Content-Lang": "en"
   ]

   @Test("Parses the status, headers, and complete body")
   func fullResponse() throws {
      let response = try parseFile("Full")
      #expect(response.statusCode == 200)
      #expect(response.headers == expectedHeaders)
      #expect(response.body == Data("hello\nworld\n".utf8))
   }

   @Test("Accepts a file ending after the last header")
   func emptyBody() throws {
      let response = try parseFile("EmptyBody")
      #expect(response.statusCode == 200)
      #expect(response.headers == expectedHeaders)
      #expect(response.body.isEmpty)
   }

   @Test("Accepts a response with no headers")
   func noHeaders() throws {
      let response = try parseFile("NoHeaders")
      #expect(response.statusCode == 200)
      #expect(response.headers.isEmpty)
      #expect(response.body == Data("hello\nworld\n".utf8))
   }

   @Test("Accepts just a status code")
   func justStatusCode() throws {
      let response = try parseFile("JustStatusCode")
      #expect(response.statusCode == 404)
      #expect(response.headers.isEmpty)
      #expect(response.body.isEmpty)
   }

   @Test("Treats everything after the first blank line as body data")
   func headersAsBody() throws {
      let response = try parseFile("HeadersAsBody")
      let text = "Content-Type: application/json; charset=utf-8\nContent-Lang: en\n\nhello\nworld\n"
      #expect(response.statusCode == 200)
      #expect(response.headers.isEmpty)
      #expect(response.body == Data(text.utf8))
   }

   @Test("Reads URLs, timestamps, and empty header values", arguments: ["\n", "\r\n"])
   func headerValues(newline: String) throws {
      let text = [
         "201",
         "Location: https://example.com:8080/articles/1",
         "Date: Mon, 14 Dec 2026 12:00:00 GMT",
         "X-Empty:",
         "",
         "created"
      ].joined(separator: newline)
      let response = try ResponseParser.parse(Data(text.utf8), source: source)
      #expect(response.statusCode == 201)
      #expect(response.headers["Location"] == "https://example.com:8080/articles/1")
      #expect(response.headers["Date"] == "Mon, 14 Dec 2026 12:00:00 GMT")
      #expect(response.headers["X-Empty"] == "")
      #expect(response.body == Data("created".utf8))
   }

   @Test("Uses the last value of a repeated header and recognizes lowercase content-type")
   func headerNames() throws {
      let text = "200\nContent-Type: text/plain\ncontent-type: application/json\nX-Id: 1\nx-id: 2"
      let response = try ResponseParser.parse(Data(text.utf8), source: source)
      #expect(response.headers == ["Content-Type": "application/json", "x-id": "2"])
      #expect(response.body.isEmpty)
   }

   @Test("Preserves body bytes, including the original line endings", arguments: [
      Data(),
      Data([0x00, 0xFF, 0x0A, 0x0D, 0x0A, 0xA0, 0x0D]),
      Data("hello\r\n\r\nworld".utf8),
      Data("\nhello\n\n".utf8)
   ])
   func rawBody(_ body: Data) throws {
      let file = Data("200\r\nContent-Type: application/octet-stream\r\n\r\n".utf8) + body
      let response = try ResponseParser.parse(file, source: source)
      #expect(response.body == body)
      #expect(response.body.startIndex == 0)
   }

   @Test("Reports errors in the status line", arguments: ["NoStatusCode", "IncorrectStatusCode"])
   func invalidStatusFile(name: String) throws {
      let url = try resource(name)
      let error = ResponseFileError(url: url, line: 1, reason: .incorrectStatusCodeData)
      #expect(throws: error) {
         try parseFile(name)
      }
   }

   @Test("Reports the offending header and its location")
   func invalidHeaderFile() throws {
      let url = try resource("IncorrectHeader")
      let error = ResponseFileError(url: url, line: 2, reason: .incorrectHeader("SomeHeader"))
      #expect(throws: error) {
         try parseFile("IncorrectHeader")
      }
      #expect(error.localizedDescription.contains(url.path))
      #expect(error.localizedDescription.contains("line 2"))
   }

   @Test("Rejects malformed input with a source URL and a line number", arguments: [
      (Data(), 1, ResponseParserError.statusCodeMissed),
      (Data([0xFF]), 1, .incorrectStatusCodeData),
      (Data("200\nX: ok\n".utf8) + Data([0xFF]), 3, .incorrectHeaderData),
      (Data("200\r\nX: ok\r\n : value".utf8), 3, .incorrectHeader(" : value"))
   ])
   func malformedData(data: Data, line: Int, reason: ResponseParserError) {
      let error = ResponseFileError(url: source, line: line, reason: reason)
      #expect(throws: error) {
         try ResponseParser.parse(data, source: source)
      }
   }

   // MARK: - Resources

   private func resource(_ name: String) throws -> URL {
      try #require(Bundle.module.url(forResource: name, withExtension: "response"))
   }

   private func parseFile(_ name: String) throws -> StubResponse {
      let url = try resource(name)
      return try ResponseParser.parse(Data(contentsOf: url), source: url)
   }
}
