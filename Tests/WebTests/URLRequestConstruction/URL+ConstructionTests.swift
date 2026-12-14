//
//  URL+ConstructionTests.swift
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
import Web

import Foundation
import Testing

@Suite("URL construction extensions")
struct URLConstructionTests {
   private let baseURL = URL(string: "https://api.service.com/v1/")

   // MARK: - Tests

   @Test("Constructed path and base URL")
   func makeWithPathAndBaseURL() throws {
      let expectedURL = URL(string: "https://api.service.com/v1/test/endpoint")
      let url = try URL(path: "test/endpoint", baseURL: baseURL)
      #expect(url.absoluteString == expectedURL?.absoluteString)
   }

   @Test("Constructed from path only if path is full URL")
   func makeWhenPathIsFullURL() throws {
      let expectedURL = URL(string: "https://api.other.service.com/v1/test/endpoint")
      let url = try URL(path: "https://api.other.service.com/v1/test/endpoint", baseURL: baseURL)
      #expect(url.absoluteString == expectedURL?.absoluteString)
   }

   @Test("Constructed with query")
   func makeWithQuery() throws {
      let expected = "https://api.service.com/v1/test/endpoint?params%5Bkey%5D=value"
      let query = ["params": ["key": "value"]]
      let url = try URL(path: "test/endpoint", baseURL: baseURL, query: query)
      #expect(url.absoluteString == expected)
   }

   @Test("Constructed with empty query")
   func makeWithEmptyQuery() throws {
      let expectedURL = URL(string: "https://api.service.com/v1/test/endpoint")
      let url = try URL(path: "test/endpoint", baseURL: baseURL, query: [:])
      #expect(url.absoluteString == expectedURL?.absoluteString)
   }

   @Test("Leaves the path unchanged when no query items remain", arguments: [
      "articles", "articles#top", "articles?sort=date#top"
   ])
   func noEncodedItems(path: String) throws {
      let query: [String: Int?] = ["page": nil]
      let omitted = try URL(path: path, baseURL: baseURL, query: query)
      let empty = try URL(path: path, baseURL: baseURL, query: ["tags": [String]()])
      let expected = try URL(path: path, baseURL: baseURL)
      #expect(omitted.absoluteString == expected.absoluteString)
      #expect(empty.absoluteString == expected.absoluteString)
   }

   @Test("Appends only the supplied values before the fragment", arguments: [
      ("articles?#top", "articles?page=2#top"),
      ("articles?sort=date#top", "articles?sort=date&page=2#top"),
      ("articles?sort=date&#top", "articles?sort=date&page=2#top")
   ])
   func appendOptionalItems(path: String, expected: String) throws {
      let page: Int? = 2
      let url = try URL(path: path, baseURL: nil, query: ["page": page, "limit": nil])
      #expect(url.absoluteString == expected)
   }

   @Test("Constructed with query in path")
   func makeWithQueryInPath() throws {
      let expected = "https://api.service.com/v1/test/endpoint?params%5Bkey%5D=value"
      let url = try URL(path: "test/endpoint?params[key]=value", baseURL: baseURL)
      #expect(url.absoluteString == expected)
   }

   @Test("Constructed by merging query in path and query dictionary")
   func makeByMergingQuery() throws {
      let expected = "https://api.service.com/v1/test/endpoint?"
         + "params%5Bkey%5D=value&params%5Bother_key%5D=other_value"
      let url = try URL(
         path: "test/endpoint?params[key]=value",
         baseURL: baseURL,
         query: ["params": ["other_key": "other_value"]]
      )
      #expect(url.absoluteString == expected)
   }

   @Test("Throws construction error")
   func throwConstructionError() throws {
      let path = "https:// test endpoint"
      #expect(throws: URLConstructionError.cannotConstructURL(path: path, baseURL: baseURL)) {
         try URL(path: path, baseURL: baseURL)
      }
   }
}
