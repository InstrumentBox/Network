//
//  StringBodyConverter.swift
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

/// An error that can occur when encoding a string as a request body.
public enum StringBodyConverterError: Error {
   /// The converter couldn't represent the supplied string in the selected encoding.
   case cannotConvertToData(String)
}

/// Encodes plain text using the character encoding you specify.
public struct StringBodyConverter: BodyConverter {
   private let encoding: String.Encoding
   private let allowLossyConversion: Bool

   // MARK: - Init

   /// Creates a plain text converter.
   ///
   /// - Parameters:
   ///   - encoding: The character encoding for the body. Defaults to UTF-8.
   ///   - allowLossyConversion: Whether to replace or omit characters that the encoding
   ///                           can't represent. Defaults to `false`.
   public init(encoding: String.Encoding = .utf8, allowLossyConversion: Bool = false) {
      self.encoding = encoding
      self.allowLossyConversion = allowLossyConversion
   }

   // MARK: - BodyConverter

   /// The media type `text/plain` without a charset parameter.
   public var contentType: String {
      "text/plain"
   }

   /// Encodes the string using the selected character encoding.
   ///
   /// - Parameters:
   ///   - body: The text to send.
   /// - Returns: The encoded text.
   /// - Throws:  `StringBodyConverterError.cannotConvertToData` if encoding fails.
   public func convert(_ body: String) throws -> Data {
      guard let data = body.data(using: encoding, allowLossyConversion: allowLossyConversion) else {
         throw StringBodyConverterError.cannotConvertToData(body)
      }

      return data
   }
}
