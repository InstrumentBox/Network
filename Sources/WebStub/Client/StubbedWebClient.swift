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

/// A web client that reads responses from local files or forwards requests to another client.
///
/// Use ``stubChain(for:)`` to register responses for each request type before executing it.
/// See <doc:GettingStarted> for a complete test.
public actor StubbedWebClient: WebClient {
   private var stubChainRegistry: [String: StubChain] = [:]

   private let configuration: Configuration

   // MARK: - Init
   
   /// Creates a client with no registered responses.
   ///
   /// - Parameters:
   ///   - configuration: Settings for fallback and latency. Both are disabled by default.
   public init(configuration: Configuration = Configuration()) {
      self.configuration = configuration
   }

   // MARK: - Registry
   
   /// Returns the response chain for a request type, creating an empty chain if needed.
   ///
   /// All instances of the same request type share one chain, regardless of their parameters.
   ///
   /// - Parameters:
   ///   - request: The request type to look up.
   /// - Returns: The chain registered for this type on this client.
   public func stubChain(for request: (some Request).Type) -> StubChain {
      let key = key(for: request)
      if let chain = stubChainRegistry[key] {
         return chain
      }

      let chain = StubChain(configuration: configuration)
      stubChainRegistry[key] = chain
      return chain
   }

   private func key(for request: (some Request).Type) -> String {
      return String(reflecting: request)
   }

   // MARK: - WebClient

   /// Executes the next entry in the chain for the request's type.
   ///
   /// For a file entry, the client calls `toURLRequest(with:)` with a `nil` base URL and
   /// processes the saved response using the request's validator and converters.
   ///
   /// - Parameters:
   ///   - request: The request to execute.
   /// - Returns: The converted response or the result from the fallback client.
   /// - Throws:  ``StubbedWebClientError`` if no entry is available and automatic fallback can't
   ///            handle the request. Errors from building the request, reading or processing the
   ///            response, and executing a fallback request also propagate to the caller.
   public func execute<SuccessObject: Sendable>(
      _ request: some Request<SuccessObject>
   ) async throws -> SuccessObject {
      let requestType = type(of: request)
      let key = key(for: requestType)
      guard let chain = stubChainRegistry[key] else {
         return try await fallbackRequestOrThrowError(
            request,
            possibleError: StubbedWebClientError.cannotFindResponseChain("\(requestType)")
         )
      }

      guard let execution = await chain.dequeueNextExecution() else {
         return try await fallbackRequestOrThrowError(
            request,
            possibleError: StubbedWebClientError.cannotFindRequestExecution("\(requestType)")
         )
      }

      return try await execution.execute(request)
   }

   private func fallbackRequestOrThrowError<SuccessObject: Sendable>(
      _ request: some Request<SuccessObject>,
      possibleError: Error
   ) async throws -> SuccessObject {
      if configuration.fallbackRequestsIfNoResponsesRegistered, let client = configuration.fallbackWebClient {
         return try await client.execute(request)
      } else {
         throw possibleError
      }
   }
}
