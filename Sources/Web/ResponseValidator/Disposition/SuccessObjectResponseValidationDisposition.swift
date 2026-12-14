//
//  SuccessObjectResponseValidationDisposition.swift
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

/// Uses the request's success converter to produce a return value.
public struct SuccessObjectResponseValidationDisposition: ResponseValidationDisposition {
   // MARK: - Init
   
   /// Creates a disposition for a successful response.
   public init() { }

   // MARK: - ResponseValidationDisposition

   /// Converts a successful response.
   ///
   /// - Parameters:
   ///   - response: The HTTP response to convert.
   ///   - request: The request that supplies the success converter.
   /// - Returns: The value produced by the success converter.
   /// - Throws:  The converter's error if conversion fails.
   public func processResponse<SuccessObject: Sendable>(
      _ response: Response,
      for request: some Request<SuccessObject>
   ) throws -> SuccessObject {
      try request.successObjectResponseConverter.convert(response)
   }
}
