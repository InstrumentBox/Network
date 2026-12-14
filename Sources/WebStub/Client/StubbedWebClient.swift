//
//  StubbedWebClient.swift
//
//  Copyright © 2023 Aleksei Zaikin.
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

/// A web client that simulates HTTP responses and errors or forwards requests to another client.
///
/// Use ``stubChain(for:)`` to configure the default responses for a request type. Use
/// ``stubChain(for:matching:)`` for specific parameter values. See <doc:GettingStarted>.
public actor StubbedWebClient: WebClient {
   private struct Rule {
      let matches: @Sendable (any Request) -> Bool
      let chain: StubChain
   }

   private struct Routes {
      var rules: [Rule] = []
      var defaultChain: StubChain?

      func chain(for request: any Request) -> StubChain? {
         rules.first { $0.matches(request) }?.chain ?? defaultChain
      }
   }

   private var registry: [ObjectIdentifier: Routes] = [:]
   private let configuration: Configuration

   /// All attempted requests in the order the client received them, including failed calls.
   ///
   /// The client retains requests until you call ``resetHistory()`` or ``reset()``.
   public private(set) var requests: [any Request] = []

   // MARK: - Init

   /// Creates a client with no registered responses or request history.
   ///
   /// - Parameters:
   ///   - configuration: The settings for latency, forwarding, and chain exhaustion.
   public init(configuration: Configuration = Configuration()) {
      self.configuration = configuration
   }

   // MARK: - Registry

   /// Returns the default response chain for a request type, creating one if needed.
   ///
   /// - Parameters:
   ///   - request: The request type to look up.
   /// - Returns: The chain used when no predicate matches.
   public func stubChain(for request: (some Request).Type) -> StubChain {
      let key = ObjectIdentifier(request)
      if let chain = registry[key]?.defaultChain { return chain }

      let chain = StubChain(configuration: configuration)
      registry[key, default: Routes()].defaultChain = chain
      return chain
   }

   /// Registers a new chain for requests that satisfy a condition.
   ///
   /// The first matching rule wins, even if its chain is empty. If none match, the
   /// client looks up the default chain for this request type.
   ///
   /// - Parameters:
   ///   - request: The request type to match.
   ///   - predicate: A condition to evaluate against each request of this type.
   /// - Returns: A new empty chain dedicated to this rule.
   public func stubChain<R: Request>(
      for request: R.Type,
      matching predicate: @escaping @Sendable (R) -> Bool
   ) -> StubChain {
      let chain = StubChain(configuration: configuration)
      let rule = Rule(matches: { request in
         guard let typed = request as? R else { return false }
         return predicate(typed)
      }, chain: chain)
      registry[ObjectIdentifier(request), default: Routes()].rules.append(rule)
      return chain
   }

   // MARK: - History

   /// Returns the history for one request type, including calls to the fallback client.
   ///
   /// - Parameters:
   ///   - type: The exact request type to look up.
   /// - Returns: The matching requests in arrival order.
   public func requests<R: Request>(of type: R.Type) -> [R] {
      requests.compactMap { request in
         guard ObjectIdentifier(Swift::type(of: request)) == ObjectIdentifier(type) else {
            return nil
         }
         return request as? R
      }
   }

   /// Clears the request history without changing the registered responses.
   public func resetHistory() {
      requests.removeAll()
   }

   /// Removes all routing rules, chains, and recorded requests.
   ///
   /// Existing references to chains still work, but the client no longer uses those chains.
   /// Calls that already selected a chain may finish.
   public func reset() {
      registry.removeAll()
      resetHistory()
   }

   // MARK: - WebClient

   /// Records the request, selects a chain, and executes its next entry.
   ///
   /// Local entries use the current request's URL, validator, and converters. A forwarded
   /// request uses the fallback client's configuration and skips the simulated delay.
   ///
   /// - Parameters:
   ///   - request: The request to execute.
   /// - Returns: The converted response or the result from the fallback client.
   /// - Throws:  A lookup or playback error, a registered failure, or an error from building
   ///            the request, loading the response, processing it, or forwarding the call.
   public func execute<SuccessObject: Sendable>(
      _ request: some Request<SuccessObject>
   ) async throws -> SuccessObject {
      requests.append(request)
      try Task.checkCancellation()
      let requestType = type(of: request)
      let chain = registry[ObjectIdentifier(requestType)]?.chain(for: request)
      if let execution = try await chain?.dequeueNextExecution() {
         return try await execution.execute(request, configuration: configuration)
      }

      if configuration.fallbackRequestsIfNoResponsesRegistered,
         let fallback = configuration.fallbackWebClient {
         return try await fallback.execute(request)
      }

      let name = String(describing: requestType)
      if chain == nil {
         throw StubbedWebClientError.cannotFindResponseChain(name)
      }
      throw StubbedWebClientError.cannotFindRequestExecution(name)
   }
}
