//
//  URLEncoderTests.swift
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

@Suite("URLEncoder")
struct URLEncoderTests {
   let encoder = URLEncoder()

   // MARK: - Tests

   @Test("Encodes path segments without changing URL structure", arguments: [
      ("a/b?c#d% e", "a%2Fb%3Fc%23d%25%20e"),
      ("scheme:value", "scheme%3Avalue"),
      ("..", "%2E%2E"),
      (".", "%2E"),
      ("a.b", "a.b"),
      ("я", "%D1%8F")
   ])
   func encodePathSegment(value: String, expected: String) throws {
      #expect(try URLEncoder.encodePathSegment(value) == expected)
   }

   @Test("Rejects empty path segments")
   func emptyPathSegment() {
      #expect(throws: URLEncoderError.self) {
         try URLEncoder.encodePathSegment("")
      }
   }

   @Test("Encodes bool as literal")
   func testEncodeBool() throws {
      let value = try encoder.encode(["bool": true])
      #expect(value == "bool=true")
   }

   @Test("Encodes number with bool as literal")
   func encodeNumberWithBool() throws {
      let value = try encoder.encode(["bool": NSNumber(value: true)])
      #expect(value == "bool=true")
   }

   @Test("Encodes array key with brackets")
   func encodeArray() throws {
      let value = try encoder.encode(["array": [42]])
      #expect(value == "array%5B%5D=42")
   }

   @Test("Encodes by using percent escaping")
   func encodePercentEscapedValues() throws {
      let value = try encoder.encode(["greeting": "hello world"])
      #expect(value == "greeting=hello%20world")
   }

   @Test("Encodes dictionary")
   func encodeDictionary() throws {
      let value = try encoder.encode(["dict": ["value": 42]])
      #expect(value == "dict%5Bvalue%5D=42")
   }

   @Test("Omits nil values and preserves empty strings and literal text")
   func optionalStrings() throws {
      let query: [String: String?] = ["q": nil, "sort": "red fox", "empty": "", "text": "nil"]
      let value = try encoder.encode(query)
      #expect(value == "empty=&sort=red%20fox&text=nil")
   }

   @Test("Produces no query when every value is missing")
   func allValuesMissing() throws {
      #expect(try encoder.encode(["page": nil]) == "")
      let tags: [String?] = [nil, nil]
      #expect(try encoder.encode(["tags": tags, "filter": ["limit": Int?.none]]) == "")
   }

   @Test("Unwraps nested optionals stored in a Sendable dictionary")
   func nestedOptionals() throws {
      let absent: Int?? = .some(nil)
      let present: Int?? = .some(42)
      let query: [String: any Sendable] = ["absent": absent, "present": present]
      #expect(try encoder.encode(query) == "present=42")
   }

   @Test("Applies array and Boolean strategies after unwrapping optional values")
   func optionalCollections() throws {
      let encoder = URLEncoder(
         arrayKeyEncoding: URLEncoder.NoBracketsArrayKeyEncoding(),
         boolEncoding: URLEncoder.NumericBoolEncoding()
      )
      let flags: [Bool?]? = [true, nil, false]
      let filter: [String: [Bool?]?] = ["flags": flags, "extra": nil]
      let value = try encoder.encode(["filter": filter])
      #expect(value == "filter%5Bflags%5D=1&filter%5Bflags%5D=0")
   }

   @Test("Encodes in the same order")
   func encodeTwoTimes() throws {
      let firstValue = try encoder.encode(["foo": "bar", "baz": 42])
      let secondValue = try encoder.encode(["baz": 42, "foo": "bar"])
      #expect(firstValue == secondValue)
   }
}
