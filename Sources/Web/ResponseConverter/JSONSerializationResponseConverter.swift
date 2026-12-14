//
//  JSONSerializationResponseConverter.swift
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

/// An error that can occur when casting a parsed JSON value.
public enum JSONSerializationResponseConverterError: Error {
   /// The parsed JSON value doesn't match the requested type.
   ///
   /// - Parameters:
   ///   - expected: The name of the requested type.
   ///   - given: The name of the type returned by `JSONSerialization`.
   case typeMismatch(expected: String, given: String)
}

/// Parses a JSON response with `JSONSerialization` and casts the result to the expected type.
///
/// The default options allow top-level numbers and strings. A JSON string must include
/// its surrounding quotes. For plain text, use ``StringResponseConverter``.
public struct JSONSerializationResponseConverter<ConvertedResponse: Sendable>: ResponseConverter {
   private let options: JSONSerialization.ReadingOptions

   // MARK: - Init

   /// Creates a converter with the specified JSON reading options.
   ///
   /// - Parameters:
   ///   - options: Options to pass to `JSONSerialization`. Defaults to `[.fragmentsAllowed]`.
   public init(options: JSONSerialization.ReadingOptions = [.fragmentsAllowed]) {
      self.options = options
   }

   // MARK: - ResponseConverter

   /// Parses the response body and checks the type of the result.
   ///
   /// - Parameters:
   ///   - response: The HTTP response containing the JSON data.
   /// - Returns: The parsed value cast to the requested type.
   /// - Throws:  A parsing error from `JSONSerialization` or
   ///            `JSONSerializationResponseConverterError.typeMismatch` if the cast fails.
   public func convert(_ response: Response) throws -> ConvertedResponse {
      let json = try JSONSerialization.jsonObject(with: response.body, options: options)
      guard let convertedResponse = json as? ConvertedResponse else {
         throw JSONSerializationResponseConverterError.typeMismatch(
            expected: "\(ConvertedResponse.self)",
            given: "\(type(of: json))"
         )
      }

      return convertedResponse
   }
}
