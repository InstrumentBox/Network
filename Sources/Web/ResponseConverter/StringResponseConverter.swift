//
//  StringResponseConverter.swift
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

/// An error that can occur when decoding a response as text.
public enum StringResponseConverterError: Error {
   /// The body couldn't be decoded using the selected character encoding.
   case cannotConvertToString
}

/// Decodes the response body as plain text.
///
/// The converter ignores the charset in the response headers and uses the encoding
/// you specify.
public struct StringResponseConverter: ResponseConverter {
   private let encoding: String.Encoding

   // MARK: - Init

   /// Creates a plain text response converter.
   ///
   /// - Parameters:
   ///   - encoding: The character encoding of the response body. Defaults to UTF-8.
   public init(encoding: String.Encoding = .utf8) {
      self.encoding = encoding
   }

   // MARK: - ResponseConverter

   /// Decodes the bytes using the selected character encoding.
   ///
   /// - Parameters:
   ///   - response: The HTTP response containing the text.
   /// - Returns: The decoded text.
   /// - Throws:  `StringResponseConverterError.cannotConvertToString` if decoding fails.
   public func convert(_ response: Response) throws -> String {
      guard let string = String(data: response.body, encoding: encoding) else {
         throw StringResponseConverterError.cannotConvertToString
      }

      return string
   }
}
