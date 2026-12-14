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

/// An error that can occur when adding an entry to a ``StubChain``.
public enum StubChainError: Error, Equatable {
   /// The chain needs a fallback client, but the configuration doesn't specify one.
   case cannotRegisterFallbackExecution
}

/// An ordered sequence of responses for one request type.
///
/// Each entry can serve one or more requests. Once the chain reaches its last entry, it keeps
/// using that entry until you add another one or call ``reset()``. A call counts as a use even
/// if it throws.
public actor StubChain {
   private var records: [StubChain.Record] = []

   private let configuration: StubbedWebClient.Configuration

   // MARK: - Init

   init(configuration: StubbedWebClient.Configuration) {
      self.configuration = configuration
   }

   // MARK: - Registrations
   
   /// Appends a response from a local file.
   ///
   /// The client reads the file when it first uses this entry. It caches the parsed response,
   /// including the original request, for subsequent uses. See <doc:GettingStarted> for the
   /// file format.
   ///
   /// - Parameters:
   ///   - responseURL: The file URL of the saved response.
   ///   - usageCount: The number of calls to serve before moving to the next entry, if any.
   ///                 Defaults to `1`.
   public func registerResponse(at responseURL: URL, usageCount: Int = 1) {
      let execution = FilenameRequestExecution(responseURL: responseURL, latency: configuration.latency)
      let record = StubChain.Record(execution: execution, usageCount: usageCount)
      records.append(record)
   }
   
   /// Appends an entry that forwards requests to the configured fallback client.
   ///
   /// This entry works even when automatic fallback for unregistered requests is disabled.
   ///
   /// - Parameters:
   ///   - usageCount: The number of calls to forward before moving to the next entry, if any.
   ///                 Defaults to `1`.
   /// - Throws: ``StubChainError/cannotRegisterFallbackExecution`` if no fallback client is set.
   public func registerFallbackResponse(usageCount: Int = 1) throws {
      guard let fallbackWebClient = configuration.fallbackWebClient else {
         throw StubChainError.cannotRegisterFallbackExecution
      }

      let execution = FallbackRequestExecution(webClient: fallbackWebClient)
      let record = StubChain.Record(execution: execution, usageCount: usageCount)
      records.append(record)
   }
   
   /// Removes all entries while keeping the chain registered for its request type.
   public func reset() {
      records = []
   }

   // MARK: - Access

   func dequeueNextExecution() async -> (any RequestExecution)? {
      var record = records.first
      if await record?.isExhausted ?? false {
         if records.count > 1 {
            records = Array(records.dropFirst())
            record = records.first
         }
      }

      await record?.increaseUsageCount()
      return record?.execution
   }
}
