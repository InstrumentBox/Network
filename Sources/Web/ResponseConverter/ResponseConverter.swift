//
//  ResponseConverter.swift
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

/// Converts an HTTP response into a value or an API error.
///
/// A ``Request`` provides separate converters for successful responses and API errors.
/// Both receive the full ``Response``, including its status code and headers.
/// See <doc:ConvertResponse> for examples.
public protocol ResponseConverter<ConvertedResponse>: Sendable {
   /// The value this converter produces.
   associatedtype ConvertedResponse: Sendable

   /// Converts a response to the expected type.
   ///
   /// - Parameters:
   ///   - response: The HTTP response to convert.
   /// - Returns: The converted value, which may itself be an API error.
   /// - Throws:  An error if the converter can't produce the expected value.
   func convert(_ response: Response) throws -> ConvertedResponse
}
