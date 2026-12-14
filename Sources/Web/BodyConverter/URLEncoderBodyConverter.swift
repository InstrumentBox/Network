//
//  URLEncoderBodyConverter.swift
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

/// Encodes a dictionary as an `application/x-www-form-urlencoded` request body.
///
/// The converter uses ``URLEncoder`` to format the fields and ``StringBodyConverter`` to
/// turn the resulting string into bytes.
public struct URLEncoderBodyConverter: BodyConverter {
   /// The form fields accepted when using this converter with a request.
   public typealias Body = [String: any Sendable]

   private let encoder: URLEncoder
   private let encoding: String.Encoding
   private let allowLossyConversion: Bool

   // MARK: - Init

   /// Creates a converter for URL-encoded form fields.
   ///
   /// - Parameters:
   ///   - encoder: The encoder that formats the fields. Defaults to `URLEncoder()`.
   ///   - encoding: The character encoding for the resulting string. Defaults to UTF-8.
   ///   - allowLossyConversion: Whether to replace or omit characters that the encoding
   ///                           can't represent. Defaults to `false`.
   public init(
      encoder: URLEncoder = URLEncoder(),
      encoding: String.Encoding = .utf8,
      allowLossyConversion: Bool = false
   ) {
      self.encoder = encoder
      self.encoding = encoding
      self.allowLossyConversion = allowLossyConversion
   }

   // MARK: - BodyConverter

   /// The media type `application/x-www-form-urlencoded`.
   public var contentType: String {
      "application/x-www-form-urlencoded"
   }

   /// Encodes the form fields as a request body.
   ///
   /// - Parameters:
   ///   - body: The field names and values to send.
   /// - Returns: The URL-encoded form data.
   /// - Throws:  An error if the URL encoder or string converter fails.
   public func convert(_ body: Body) throws -> Data {
      try convert(body as [String: (any Sendable)?])
   }

   /// Encodes form fields, omitting `nil` values and preserving empty strings.
   ///
   /// - Parameters:
   ///   - body: The field names and optional values to send.
   /// - Returns: The URL-encoded form data.
   /// - Throws:  An error if the URL encoder or string converter fails.
   public func convert(_ body: [String: (any Sendable)?]) throws -> Data {
      let encoded = try encoder.encode(body)
      let converter = StringBodyConverter(
         encoding: encoding,
         allowLossyConversion: allowLossyConversion
      )
      return try converter.convert(encoded)
   }
}
