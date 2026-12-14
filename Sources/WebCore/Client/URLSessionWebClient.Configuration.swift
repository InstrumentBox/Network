//
//  URLSessionWebClient.Configuration.swift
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

extension URLSessionWebClient {
   /// Settings for a web client and its underlying `URLSession`.
   ///
   /// Choose ``default`` or ``ephemeral`` and set the properties before creating the client.
   /// The client retains this configuration. Avoid changing it while requests are in flight.
   /// Background sessions are unsupported.
   public class Configuration: @unchecked Sendable {
      /// The base URL the client passes to each request's `toURLRequest(with:)` method.
      ///
      /// To keep a path prefix, end the base URL with a slash and use a relative request path.
      /// For example, `articles` resolves to `https://api.example.com/v1/articles` with a base URL
      /// of `https://api.example.com/v1/`. The default is `nil`.
      public var baseURL: URL?

      /// The authorizer that supplies credentials before the client sends a request.
      ///
      /// The default is `nil`. See <doc:AuthorizeRequest>.
      public var requestAuthorizer: (any RequestAuthorizer)?

      /// The handlers for session-level authentication challenges, in priority order.
      ///
      /// The first handler that accepts a challenge determines the result. If no handler
      /// accepts it, `URLSession` uses its default behavior. See <doc:EvaluateServerTrust>.
      public var urlAuthenticationHandlers: [any URLAuthenticationHandler]?

      /// The handler that checks responses for a second authentication step before validation.
      ///
      /// The default is `nil`. See <doc:Handle2FAChallenge>.
      public var twoFactorAuthenticationHandler: (any TwoFactorAuthenticationHandler)?

      /// The settings that `URLSession` copies when the client creates the session.
      public let sessionConfiguration: URLSessionConfiguration

      // MARK: - Init

      private init(sessionConfiguration: URLSessionConfiguration) {
         self.sessionConfiguration = sessionConfiguration
      }
      
      // MARK: - Predefined

      /// A new configuration that uses the system's default URL session settings.
      public static var `default`: Configuration {
         Configuration(sessionConfiguration: .default)
      }

      /// A new configuration that keeps caches, cookies, and credentials in memory.
      public static var ephemeral: Configuration {
         Configuration(sessionConfiguration: .ephemeral)
      }
   }
}
