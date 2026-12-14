//
//  JSONEncoderBodyConverter.swift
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

/// Encodes an `Encodable` value as JSON using `JSONEncoder`.
public struct JSONEncoderBodyConverter<Body: Encodable & Sendable>: BodyConverter {
   private let encoder: JSONEncoder

   // MARK: - Init

   /// Creates a JSON body converter.
   ///
   /// - Parameters:
   ///   - encoder: The encoder to use. Pass a configured encoder to customize how it
   ///              writes dates, keys and other values. Defaults to `JSONEncoder()`.
   public init(encoder: JSONEncoder = JSONEncoder()) {
      self.encoder = encoder
   }

   // MARK: - BodyConverter

   /// The media type `application/json`.
   public var contentType: String {
      "application/json"
   }

   /// Encodes the body as JSON.
   ///
   /// - Parameters:
   ///   - body: The value to encode.
   /// - Returns: The JSON representation of the value.
   /// - Throws:  The encoder's error if encoding fails.
   public func convert(_ body: Body) throws -> Data {
      try encoder.encode(body)
   }
}
