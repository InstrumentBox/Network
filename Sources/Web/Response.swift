//
//  Response.swift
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

import Foundation

/// An HTTP response and the request that produced it.
public final class Response: Equatable, Sendable {
   /// The request associated with this response.
   public let request: URLRequest

   /// The HTTP status code, such as 200 or 404.
   public let statusCode: Int

   /// The response headers, keyed by field name.
   public let headers: [String: String]

   /// The response body, which may be empty.
   public let body: Data

   // MARK: - Init

   /// Creates a response from an HTTP request and the data returned for it.
   ///
   /// - Parameters:
   ///   - request: The request that produced the response.
   ///   - statusCode: The HTTP status code.
   ///   - headers: The response headers.
   ///   - body: The raw bytes of the response body.
   public init(request: URLRequest, statusCode: Int, headers: [String: String], body: Data) {
      self.request = request
      self.statusCode = statusCode
      self.headers = headers
      self.body = body
   }

   // MARK: - Equatable

   /// Compares two responses by request URL, status code, headers, and body.
   ///
   /// The comparison ignores the request's method, headers, and body.
   ///
   /// - Parameters:
   ///   - lhs: The first response.
   ///   - rhs: The second response.
   /// - Returns: `true` if the request URLs and all three response fields match.
   public static func ==(lhs: Response, rhs: Response) -> Bool {
      lhs.request.url == rhs.request.url &&
      lhs.statusCode == rhs.statusCode &&
      lhs.headers == rhs.headers &&
      lhs.body == rhs.body
   }

   // MARK: - Header Accessors

   func contentTypeMIME() -> MIME? {
      guard let contentType = headers["Content-Type"] else {
         return nil
      }

      let mimeString = contentType.components(separatedBy: ";")[0]
      return .parseMIMEString(mimeString)
   }
}
