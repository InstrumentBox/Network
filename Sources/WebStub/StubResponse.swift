//
//  StubResponse.swift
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

/// The HTTP status, headers, and bytes of a simulated response.
///
/// The client attaches the current request each time it uses the response. The request's
/// validator and converters process the result just as they would for a live response.
public struct StubResponse: Equatable, Sendable {
   /// The HTTP status code.
   public let statusCode: Int

   /// The HTTP response headers. For duplicate content types in a dictionary, the exact
   /// spelling `Content-Type` wins, followed by the first key in lexicographic order.
   public let headers: [String: String]

   /// The unmodified response body.
   public let body: Data

   // MARK: - Init

   /// Creates a response from raw bytes or an empty response.
   ///
   /// - Parameters:
   ///   - statusCode: The HTTP status code. Defaults to `200`.
   ///   - headers: Response headers. The client preserves the value of `Content-Type`.
   ///   - body: The bytes to return. Defaults to empty data.
   public init(statusCode: Int = 200, headers: [String: String] = [:], body: Data = Data()) {
      self.statusCode = statusCode
      self.headers = Self.headers(headers, defaultContentType: nil)
      self.body = body
   }

   /// Creates a UTF-8 text response.
   ///
   /// - Parameters:
   ///   - statusCode: The HTTP status code. Defaults to `200`.
   ///   - headers: Response headers. The default content type is `text/plain`.
   ///   - text: The text to return without an added newline.
   public init(statusCode: Int = 200, headers: [String: String] = [:], text: String) {
      self.statusCode = statusCode
      self.headers = Self.headers(headers, defaultContentType: "text/plain")
      body = Data(text.utf8)
   }

   /// Encodes a value as a JSON response.
   ///
   /// - Parameters:
   ///   - statusCode: The HTTP status code. Defaults to `200`.
   ///   - headers: Response headers. The default content type is `application/json`.
   ///   - json: The value to encode.
   /// - Throws: Any error thrown by `JSONEncoder`.
   public init(
      statusCode: Int = 200,
      headers: [String: String] = [:],
      json: some Encodable
   ) throws {
      self.statusCode = statusCode
      self.headers = Self.headers(headers, defaultContentType: "application/json")
      body = try JSONEncoder().encode(json)
   }

   private static func headers(
      _ fields: [String: String],
      defaultContentType: String?
   ) -> [String: String] {
      // Web's validator looks up this header by its canonical spelling.
      var headers = fields
      let variants = fields.keys.filter {
         $0 != "Content-Type" && $0.lowercased() == "content-type"
      }
      for name in variants {
         headers.removeValue(forKey: name)
      }
      headers["Content-Type"] = fields["Content-Type"]
         ?? variants.min().flatMap { fields[$0] }
         ?? defaultContentType
      return headers
   }
}
