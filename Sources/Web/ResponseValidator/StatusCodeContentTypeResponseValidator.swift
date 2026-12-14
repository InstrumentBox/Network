//
//  StatusCodeContentTypeResponseValidator.swift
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

/// An error that can occur when validating the response's media type.
public enum StatusCodeContentTypeResponseValidatorError: Error, Equatable {
   /// The response's media type didn't match any of the requested media types.
   ///
   /// - Parameters:
   ///   - expected: A comma-separated list of media types parsed from the request's
   ///               `Accept` header.
   ///   - received: The response's media type without parameters such as `charset`.
   case unacceptableContentType(expected: String, received: String)
}

/// Checks the status code and compares the response's media type with the request's
/// `Accept` header.
///
/// If the response has a parseable `Content-Type` and the request lists at least one
/// recognizable media type, a mismatch takes precedence over the status code. The validator
/// rejects the response even when the status code indicates success.
///
/// Otherwise, an accepted status code selects the success converter. All other codes select
/// the error converter. See <doc:ValidateResponse> for examples.
public struct StatusCodeContentTypeResponseValidator: ResponseValidator {
   private let acceptableStatusCodes: Set<Int>

   // MARK: - Init

   /// Creates a validator that treats the specified status codes as successes.
   ///
   /// - Parameters:
   ///   - acceptableStatusCodes: The status codes that select the success converter when
   ///                            the media type check passes or doesn't apply.
   public init<S: Sequence>(acceptableStatusCodes: S) where S.Element == Int {
      self.acceptableStatusCodes = Set(acceptableStatusCodes)
   }

   /// Creates a validator that accepts status codes from 200 through 299.
   public init() {
      self.init(acceptableStatusCodes: 200...299)
   }

   // MARK: - ResponseValidator

   /// Checks the response against the requested media types and configured status codes.
   ///
   /// - Parameters:
   ///   - response: The HTTP response to evaluate.
   /// - Returns: A disposition that reports a media type mismatch or uses the converter
   ///            selected by the status code.
   public func validate(_ response: Response) -> any ResponseValidationDisposition {
      let statusCodeDisposition: any ResponseValidationDisposition
      if acceptableStatusCodes.contains(response.statusCode) {
         statusCodeDisposition = SuccessObjectResponseValidationDisposition()
      } else {
         statusCodeDisposition = ErrorObjectResponseValidationDisposition()
      }

      let requestMIMEs = response.request.acceptMIMEs()
      guard let responseMIME = response.contentTypeMIME(), !requestMIMEs.isEmpty else {
         return statusCodeDisposition
      }

      guard requestMIMEs.contains(where: { requestMIME in
         responseMIME.matches(requestMIME)
      }) else {
         let error: StatusCodeContentTypeResponseValidatorError = .unacceptableContentType(
            expected: requestMIMEs.map(\.description).joined(separator: ", "),
            received: responseMIME.description
         )
         return ValidationErrorResponseValidationDisposition(error: error)
      }

      return statusCodeDisposition
   }
}
