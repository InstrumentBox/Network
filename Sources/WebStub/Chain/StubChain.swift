//
//  StubChain.swift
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

import Foundation
import Web

/// An error configuring or executing a response chain.
public enum StubChainError: WebStubError, Equatable {
   /// A fallback entry requires a configured fallback client.
   case cannotRegisterFallbackExecution

   /// The chain exhausted its entries and has no client to forward the request to.
   case missingFallbackClient

   /// The chain used its last entry and its policy rejects further calls.
   case exhausted

   /// The registered handler expects a different request type.
   case requestTypeMismatch(expected: String, received: String)

   /// A description of the chain error.
   public var errorDescription: String? {
      switch self {
         case .cannotRegisterFallbackExecution:
            "Configure a fallback client before registering a fallback entry."
         case .missingFallbackClient:
            "The stub chain is exhausted and no fallback client is configured."
         case .exhausted:
            "The stub chain has no remaining responses."
         case .requestTypeMismatch(let expected, let received):
            "The stub expects a request of type \(expected) but received \(received)."
      }
   }
}

/// An ordered sequence of responses, errors, and calls to a fallback client.
///
/// Each call reserves one use before it starts executing, even if execution fails.
/// A nonpositive usage count skips registration. See <doc:TakeMoreControl>.
public actor StubChain {
   private struct Record {
      let execution: RequestExecution
      let usageCount: Int
   }

   private let fallback: (any WebClient)?
   private var policy: ExhaustionPolicy
   private var records: [Record] = []
   private var index = 0
   private var uses = 0

   // MARK: - Init

   init(configuration: StubbedWebClient.Configuration) {
      fallback = configuration.fallbackWebClient
      policy = configuration.exhaustionPolicy
   }

   // MARK: - Responses

   /// Appends a response from a file. The first successful read caches the status, headers,
   /// and body for this entry. Each call uses its own request for validation and conversion.
   ///
   /// - Parameters:
   ///   - responseURL: The local file to read. See <doc:GettingStarted> for the format.
   ///   - usageCount: The number of calls to serve. Defaults to one.
   public func registerResponse(at responseURL: URL, usageCount: Int = 1) {
      let file = ResponseFile(url: responseURL)
      append(.stub { _, _ in try await file.load() }, usageCount: usageCount)
   }

   /// Appends a response with an optional binary body.
   ///
   /// - Parameters:
   ///   - statusCode: The HTTP status code. Defaults to `200`.
   ///   - headers: The response headers.
   ///   - body: The raw bytes to return. Defaults to empty data.
   ///   - usageCount: The number of calls to serve. Defaults to one.
   public func registerResponse(
      statusCode: Int = 200,
      headers: [String: String] = [:],
      body: Data = Data(),
      usageCount: Int = 1
   ) {
      let response = StubResponse(statusCode: statusCode, headers: headers, body: body)
      registerResponse(response, usageCount: usageCount)
   }

   /// Appends a UTF-8 text response.
   ///
   /// - Parameters:
   ///   - statusCode: The HTTP status code. Defaults to `200`.
   ///   - headers: The response headers. The default content type is `text/plain`.
   ///   - text: The text to return.
   ///   - usageCount: The number of calls to serve. Defaults to one.
   public func registerResponse(
      statusCode: Int = 200,
      headers: [String: String] = [:],
      text: String,
      usageCount: Int = 1
   ) {
      let response = StubResponse(statusCode: statusCode, headers: headers, text: text)
      registerResponse(response, usageCount: usageCount)
   }

   /// Encodes a JSON response once. If encoding fails, executing this entry throws that error.
   ///
   /// - Parameters:
   ///   - statusCode: The HTTP status code. Defaults to `200`.
   ///   - headers: The response headers. The default content type is `application/json`.
   ///   - json: The value to encode.
   ///   - usageCount: The number of calls to serve. Defaults to one.
   public func registerResponse(
      statusCode: Int = 200,
      headers: [String: String] = [:],
      json: some Encodable & Sendable,
      usageCount: Int = 1
   ) {
      guard usageCount > 0 else { return }
      let result = Result { try StubResponse(statusCode: statusCode, headers: headers, json: json) }
      append(.stub { _, _ in try result.get() }, usageCount: usageCount)
   }

   /// Appends a prepared response.
   ///
   /// - Parameters:
   ///   - response: The status, headers, and body to return.
   ///   - usageCount: The number of calls to serve. Defaults to one.
   public func registerResponse(_ response: StubResponse, usageCount: Int = 1) {
      append(.stub { _, _ in response }, usageCount: usageCount)
   }

   /// Appends a handler that inspects the URL, headers, or encoded body of each call.
   ///
   /// - Parameters:
   ///   - usageCount: The number of calls to serve. Defaults to one.
   ///   - handler: An asynchronous function that returns a response or throws an error.
   public func registerResponse(
      usageCount: Int = 1,
      _ handler: @escaping @Sendable (URLRequest) async throws -> StubResponse
   ) {
      append(.stub { _, urlRequest in try await handler(urlRequest) }, usageCount: usageCount)
   }

   /// Appends a handler that receives the original Swift request on each call.
   ///
   /// Specify the request type in the closure's parameter list. A type mismatch throws
   /// ``StubChainError/requestTypeMismatch(expected:received:)`` when the entry executes.
   ///
   /// - Parameters:
   ///   - usageCount: The number of calls to serve. Defaults to one.
   ///   - handler: An asynchronous function that returns a response or throws an error.
   public func registerResponse<R: Request>(
      usageCount: Int = 1,
      _ handler: @escaping @Sendable (R) async throws -> StubResponse
   ) {
      append(.stub { request, _ in
         guard let typed = request as? R else {
            throw StubChainError.requestTypeMismatch(
               expected: String(describing: R.self),
               received: String(describing: type(of: request))
            )
         }
         return try await handler(typed)
      }, usageCount: usageCount)
   }

   /// Simulates a failure without an HTTP response, such as a timeout.
   ///
   /// - Parameters:
   ///   - error: The error to throw when the client executes this entry.
   ///   - usageCount: The number of calls to serve. Defaults to one.
   public func registerError(_ error: any Error, usageCount: Int = 1) {
      append(.stub { _, _ in throw error }, usageCount: usageCount)
   }

   /// Appends an entry that forwards requests even when automatic forwarding is disabled.
   ///
   /// - Parameters:
   ///   - usageCount: The number of calls to forward. Defaults to one.
   /// - Throws: ``StubChainError/cannotRegisterFallbackExecution`` if no client is configured.
   public func registerFallbackResponse(usageCount: Int = 1) throws {
      guard usageCount > 0 else { return }
      guard let fallback else { throw StubChainError.cannotRegisterFallbackExecution }
      append(.fallback(fallback), usageCount: usageCount)
   }

   // MARK: - Playback

   /// Changes what happens after the last entry without resetting the chain.
   ///
   /// - Parameters:
   ///   - policy: The action to take when the chain runs out of entries.
   public func setExhaustionPolicy(_ policy: ExhaustionPolicy) {
      self.policy = policy
   }

   /// Removes the entries and resets playback. The chain retains its routing rule and policy.
   public func reset() {
      records.removeAll()
      index = 0
      uses = 0
   }

   private func append(_ execution: RequestExecution, usageCount: Int) {
      guard usageCount > 0 else { return }
      records.append(Record(execution: execution, usageCount: usageCount))
   }

   // Reserve the entry without suspending. Only the caller runs the asynchronous work.
   func dequeueNextExecution() throws -> RequestExecution? {
      guard let last = records.last else { return nil }
      if index == records.count {
         switch policy {
            case .repeatLast:
               return last.execution
            case .restart:
               index = 0
            case .fallback:
               guard let fallback else { throw StubChainError.missingFallbackClient }
               return .fallback(fallback)
            case .throwError:
               throw StubChainError.exhausted
         }
      }

      let record = records[index]
      uses += 1
      if uses == record.usageCount {
         index += 1
         uses = 0
      }
      return record.execution
   }
}
