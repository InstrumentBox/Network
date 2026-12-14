//
//  TwoFactorAuthenticationChallenge.swift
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
import Web

/// An error that ends a two-factor authentication challenge.
public enum TwoFactorAuthenticationChallengeError: Error {
   /// The handler canceled the challenge.
   case cancelled
}

/// A pending two-factor authentication challenge and its latest HTTP response.
///
/// Use this actor to read the challenge details, request another code, or submit a code.
/// Call ``complete(with:)`` or ``cancel()`` to resume the waiting client.
public actor TwoFactorAuthenticationChallenge: Sendable {
   private var continuation: UnsafeContinuation<Response, Error>?

   private var response: Response
   private let handler: any TwoFactorAuthenticationHandler
   private let session: URLSession

   // MARK: - Init

   init(response: Response, handler: any TwoFactorAuthenticationHandler, session: URLSession) {
      self.response = response
      self.handler = handler
      self.session = session
   }

   // MARK: - Response Interaction

   /// The HTTP status code of the latest response.
   public var responseStatusCode: Int {
      response.statusCode
   }

   /// Converts the latest response without completing the challenge.
   ///
   /// - Parameters:
   ///   - converter: The converter to use for the challenge response.
   /// - Returns: The value produced by the converter.
   /// - Throws:  Any error the converter throws.
   public func convertedResponse<Object: Sendable>(
      using converter: some ResponseConverter<Object>
   ) throws -> Object {
      try converter.convert(response)
   }

   // MARK: - Challenge Disposition

   /// Ends the challenge and makes the client throw
   /// ``TwoFactorAuthenticationChallengeError/cancelled``.
   public func cancel() {
      let error: TwoFactorAuthenticationChallengeError = .cancelled
      continuation?.resume(throwing: error)
      continuation = nil
   }

   /// Resends the request from the latest response and stores the new response.
   ///
   /// Use this method if repeating the request triggers a new code. The request retains
   /// any headers added by previous authentication attempts.
   ///
   /// - Throws: A session error or `URLError(.badServerResponse)` for a non-HTTP response.
   public func refresh() async throws {
      response = try await session.data(for: response.request)
   }

   /// Appends a header to the latest request, resends it, and stores the response.
   ///
   /// Check ``responseStatusCode`` if the server can reject a code. An HTTP error status
   /// doesn't cause this method to throw. Call ``complete(with:)`` to let the client
   /// validate the latest response.
   ///
   /// - Parameters:
   ///   - headerName: The HTTP header field the server expects.
   ///   - headerValue: The value to append, typically a one-time code.
   /// - Throws: A session error or `URLError(.badServerResponse)` for a non-HTTP response.
   public func authenticate(headerName: String, headerValue: String) async throws {
      var request = response.request
      request.addValue(headerValue, forHTTPHeaderField: headerName)
      response = try await session.data(for: request)
   }

   /// Ends the challenge and resumes the client.
   ///
   /// - Parameters:
   ///   - error: The error to throw from the pending request. Pass `nil` or omit this argument
   ///            to have the client validate and convert the latest response.
   public func complete(with error: Error? = nil) {
      if let error {
         continuation?.resume(throwing: error)
      } else {
         continuation?.resume(returning: response)
      }
      continuation = nil
   }

   // MARK: - Handling

   func handleIfNeeded() async throws -> Response {
      guard handler.responseRequiresTwoFactorAuthentication(response) else {
         return response
      }

      return try await withUnsafeThrowingContinuation { continuation in
         self.continuation = continuation
         handler.handle(self)
      }
   }
}
