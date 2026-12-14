//
//  DataBodyConverter.swift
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

/// Sends bytes unchanged with a media type you specify.
public struct DataBodyConverter: BodyConverter {
   /// The media type that describes the supplied bytes.
   public let contentType: String

   // MARK: - Init

   /// Creates a converter for data that's already encoded.
   ///
   /// - Parameters:
   ///   - contentType: The media type of the data, such as `application/pdf`.
   public init(contentType: String) {
      self.contentType = contentType
   }

   // MARK: - BodyConverter

   /// Passes the data through unchanged.
   ///
   /// - Parameters:
   ///   - body: The bytes to send.
   /// - Returns: The original data.
   public func convert(_ body: Data) throws -> Data { body }
}
