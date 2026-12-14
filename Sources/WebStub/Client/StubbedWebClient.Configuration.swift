//
//  StubbedWebClient.Configuration.swift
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

import Web

extension StubbedWebClient {
   /// Settings for forwarding requests and simulating network latency.
   ///
   /// Configure this object before passing it to ``StubbedWebClient``. The client stores a
   /// reference to it, so avoid changing the settings while the client is in use.
   public class Configuration: @unchecked Sendable {
      /// The client that handles explicit fallback entries and optional automatic fallback.
      ///
      /// Defaults to `nil`. Setting a client alone leaves automatic fallback disabled.
      public var fallbackWebClient: (any WebClient)?

      /// The delay to apply before validating a response from a file.
      ///
      /// Each file entry captures this policy at registration. The default is `nil`, which
      /// adds no delay.
      public var latency: (any Latency)?

      /// Whether to forward a request when its chain is missing or empty.
      ///
      /// Defaults to `false`. If ``fallbackWebClient`` is `nil`, the client throws
      /// ``StubbedWebClientError`` for these requests even when this setting is `true`.
      public var fallbackRequestsIfNoResponsesRegistered = false

      // MARK: - Init

      /// Creates a configuration with no fallback client or simulated delay.
      public init() { }
   }
}
