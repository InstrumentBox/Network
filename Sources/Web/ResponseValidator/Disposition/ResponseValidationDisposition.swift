//
//  ResponseValidationDisposition.swift
//
//  Copyright © 2024 Aleksei Zaikin.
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

/// A decision about how to process a response after validation.
///
/// The client asks a ``ResponseValidator`` for a disposition, then calls
/// ``processResponse(_:for:)`` to obtain the result or throw an error.
public protocol ResponseValidationDisposition: Sendable {
   /// Processes a response according to the validator's decision.
   ///
   /// - Parameters:
   ///   - response: The HTTP response to process.
   ///   - request: The request that produced the response.
   /// - Returns: The request's success value.
   /// - Throws:  A validation error, an API error or a conversion error.
   func processResponse<SuccessObject: Sendable>(
      _ response: Response,
      for request: some Request<SuccessObject>
   ) throws -> SuccessObject
}
