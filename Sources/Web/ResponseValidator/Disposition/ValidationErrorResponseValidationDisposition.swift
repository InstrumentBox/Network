//
//  ValidationErrorResponseValidationDisposition.swift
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

/// Rejects a response with a validation error without calling either response converter.
public struct ValidationErrorResponseValidationDisposition: ResponseValidationDisposition {
   let error: any Error

   // MARK: - Init

   /// Creates a disposition that reports the given validation error.
   ///
   /// - Parameters:
   ///   - error: The error to throw when processing the response.
   public init(error: some Error) {
      self.error = error
   }

   // MARK: - ResponseValidationDisposition

   /// Throws the validation error stored in this disposition.
   ///
   /// - Parameters:
   ///   - response: The response the validator rejected.
   ///   - request: The request that produced the response.
   /// - Throws: The error passed to ``init(error:)``.
   public func processResponse<SuccessObject: Sendable>(
      _ response: Response,
      for request: some Request<SuccessObject>
   ) throws -> SuccessObject {
      throw error
   }
}
