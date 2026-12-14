//
//  BodyConverter.swift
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

/// Encodes a value as an HTTP request body and supplies its media type.
///
/// The request uses the converter's media type unless you supply a `Content-Type` header.
/// See <doc:ConvertBody> for examples.
public protocol BodyConverter<Body>: Sendable {
   /// The type of value this converter accepts.
   associatedtype Body: Sendable

   /// The `Content-Type` header value for a request or multipart field.
   var contentType: String { get }

   /// Encodes a value for a request or multipart field.
   ///
   /// - Parameters:
   ///   - body: The value to encode.
   /// - Returns: The encoded bytes.
   /// - Throws:  An error if the converter can't encode the value.
   func convert(_ body: Body) throws -> Data
}
