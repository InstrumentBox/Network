//
//  Request.swift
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

/// An HTTP operation that specifies how to build the request and interpret the response.
///
/// Declare a request with an HTTP method macro or implement this protocol directly.
/// See <doc:FirstRequest> for both approaches.
public protocol Request<SuccessObject>: Sendable {
   /// The value the client returns when the request succeeds.
   associatedtype SuccessObject: Sendable

   /// The error the client throws when the validator selects the error converter.
   associatedtype ErrorObject: Error

   /// The converter that reads a successful response and produces a ``SuccessObject``.
   var successObjectResponseConverter: any ResponseConverter<SuccessObject> { get }

   /// The converter that reads an API error response and produces an ``ErrorObject``.
   var errorObjectResponseConverter: any ResponseConverter<ErrorObject> { get }

   /// The validator that decides how to process a response.
   ///
   /// A validator can select either converter or reject the response before conversion.
   /// The default is ``StatusCodeContentTypeResponseValidator``.
   var responseValidator: any ResponseValidator { get }

   /// Builds the URL request for this operation.
   ///
   /// - Parameters:
   ///   - baseURL: The client's base URL for relative paths, or `nil` if none is available.
   /// - Returns: A request with the URL, HTTP method, headers, and body to send.
   /// - Throws:  An error if the URL, parameters, or body can't be encoded.
   func toURLRequest(with baseURL: URL?) throws -> URLRequest
}

extension Request {
   /// The default validator, which checks the status code and the response's media type.
   public var responseValidator: any ResponseValidator {
      StatusCodeContentTypeResponseValidator()
   }
}
