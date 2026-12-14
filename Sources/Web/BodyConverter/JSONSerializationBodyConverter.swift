//
//  JSONSerializationBodyConverter.swift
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

/// Serializes a JSON value using Foundation's `JSONSerialization`.
///
/// By default, pass a valid JSON array or dictionary. Use `.fragmentsAllowed` to send a
/// top-level scalar such as a number or a string.
public struct JSONSerializationBodyConverter: BodyConverter {
   private let options: JSONSerialization.WritingOptions

   // MARK: - Init

   /// Creates a converter with the specified JSON writing options.
   ///
   /// - Parameters:
   ///   - options: Options to pass to `JSONSerialization`. Defaults to an empty set.
   public init(options: JSONSerialization.WritingOptions = []) {
      self.options = options
   }

   // MARK: - ResponseConverter

   /// The media type `application/json`.
   public var contentType: String {
      "application/json"
   }

   /// Serializes the body as JSON.
   ///
   /// - Parameters:
   ///   - body: A JSON value compatible with the converter's writing options.
   /// - Returns: The serialized JSON data.
   /// - Throws:  Any error that `JSONSerialization` throws while writing the data.
   public func convert(_ body: any Sendable) throws -> Data {
      try JSONSerialization.data(withJSONObject: body, options: options)
   }
}
