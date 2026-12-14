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
   /// Settings for matching requests, forwarding them, and simulating latency.
   ///
   /// The client takes a copy of these settings when you create it.
   public struct Configuration: Sendable {
      /// The client to use for explicit or automatic forwarding. Defaults to `nil`.
      public var fallbackWebClient: (any WebClient)?

      /// The delay for local responses and simulated errors. Defaults to no delay.
      public var latency: (any Latency)?

      /// The function that waits for a simulated delay, in nanoseconds.
      ///
      /// The default calls `Task.sleep(nanoseconds:)`. Supply a function that records or
      /// controls the delay to test timing without waiting for real time to pass.
      public var sleep: @Sendable (UInt64) async throws -> Void = { nanoseconds in
         try await Task.sleep(nanoseconds: nanoseconds)
      }

      /// Whether to forward requests that have no matching chain or have an empty chain.
      ///
      /// Defaults to `false`. Forwarding requires a configured ``fallbackWebClient``.
      public var fallbackRequestsIfNoResponsesRegistered = false

      /// The behavior of new chains after all their entries have been used.
      public var exhaustionPolicy: ExhaustionPolicy = .repeatLast

      // MARK: - Init

      /// Creates settings with no forwarding or latency. Chains repeat their last entry.
      public init() { }
   }
}
