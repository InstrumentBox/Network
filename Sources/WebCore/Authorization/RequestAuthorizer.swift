//
//  RequestAuthorizer.swift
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

import Web

/// Decides which requests need credentials and supplies an HTTP header for each one.
///
/// Set ``URLSessionWebClient/Configuration/requestAuthorizer`` to install your authorizer.
/// See <doc:AuthorizeRequest> for a bearer token example.
public protocol RequestAuthorizer: Sendable {
   /// Checks whether the client should ask for an authorization header.
   ///
   /// The default implementation skips requests that conform to `NonAuthorizableRequest`.
   ///
   /// - Parameters:
   ///   - request: The request the client is about to send.
   /// - Returns: `true` to add the header or `false` to skip it.
   func needsAuthorization(for request: some Request) -> Bool

   /// Provides credentials for a request that needs authorization.
   ///
   /// You can refresh an expired token before returning the header. The client appends
   /// the value to any values already set for the same field.
   ///
   /// - Parameters:
   ///   - request: The request to authorize.
   /// - Returns: The header to add before sending the request.
   /// - Throws:  An error if the authorizer can't provide credentials.
   func authorizationHeader(for request: some Request) async throws -> AuthorizationHeader
}

extension RequestAuthorizer {
   /// Skips authorization for requests marked with `@SkippedAuthorization` or declared
   /// to conform to `NonAuthorizableRequest`.
   ///
   /// - Parameters:
   ///   - request: The request the client is about to send.
   /// - Returns: `false` for a `NonAuthorizableRequest` and `true` for all other requests.
   public func needsAuthorization(for request: some Request) -> Bool {
      !(request is any NonAuthorizableRequest)
   }
}
