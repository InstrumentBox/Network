//
//  StubChainTests.swift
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
import NetworkTestUtils
import Testing
import Web
import WebStub

@Suite("Stub chain")
struct StubChainTests {
   @Test("The last entry repeats until the client has another entry to serve")
   func repeatLast() async throws {
      let client = StubbedWebClient()
      let chain = await client.stubChain(for: ValueRequest.self)
      await chain.registerResponse(text: "A", usageCount: 2)
      await chain.registerResponse(text: "B")

      let first = try await values(4, from: client)
      #expect(first == ["A", "A", "B", "B"])

      await chain.registerResponse(text: "C")
      let next = try await values(2, from: client)
      #expect(next == ["C", "C"])
   }

   @Test("Restart restores the usage count of every entry")
   func restart() async throws {
      let client = StubbedWebClient()
      let chain = await client.stubChain(for: ValueRequest.self)
      await chain.setExhaustionPolicy(.restart)
      await chain.registerResponse(text: "A", usageCount: 2)
      await chain.registerResponse(text: "B")

      let results = try await values(7, from: client)
      #expect(results == ["A", "A", "B", "A", "A", "B", "A"])
   }

   @Test("Clients copy their settings and each chain can override its exhaustion policy")
   func policyOverrides() async throws {
      var settings = StubbedWebClient.Configuration()
      settings.exhaustionPolicy = .throwError
      let client = StubbedWebClient(configuration: settings)
      settings.exhaustionPolicy = .repeatLast
      let repeating = StubbedWebClient(configuration: settings)
      let chain = await client.stubChain(for: ValueRequest.self)
      let response = StubResponse(text: "A")
      await chain.registerResponse(response)
      await repeating.stubChain(for: ValueRequest.self).registerResponse(response)

      _ = try await client.execute(ValueRequest())
      await #expect(throws: StubChainError.exhausted) {
         _ = try await client.execute(ValueRequest())
      }
      let results = try await values(2, from: repeating)
      #expect(results == ["A", "A"])

      await chain.setExhaustionPolicy(.repeatLast)
      let resumed = try await values(2, from: client)
      #expect(resumed == ["A", "A"])
   }

   @Test("Strict exhaustion takes precedence over automatic fallback and allows new entries")
   func strictExhaustion() async throws {
      var configuration = StubbedWebClient.Configuration()
      configuration.exhaustionPolicy = .throwError
      configuration.fallbackWebClient = StubbedWebClient()
      configuration.fallbackRequestsIfNoResponsesRegistered = true
      let client = StubbedWebClient(configuration: configuration)
      let chain = await client.stubChain(for: ValueRequest.self)
      await chain.registerResponse(text: "A")

      let first = try await values(1, from: client)
      #expect(first == ["A"])
      await #expect(throws: StubChainError.exhausted) {
         _ = try await client.execute(ValueRequest())
      }

      await chain.registerResponse(text: "B")
      let next = try await values(1, from: client)
      #expect(next == ["B"])
   }

   @Test("The exhaustion policy can forward calls even when automatic fallback is off")
   func fallbackOnExhaustion() async throws {
      let fallback = StubbedWebClient()
      let remote = await fallback.stubChain(for: ValueRequest.self)
      await remote.registerResponse(text: "remote")
      var configuration = StubbedWebClient.Configuration()
      configuration.fallbackWebClient = fallback
      let client = StubbedWebClient(configuration: configuration)
      let chain = await client.stubChain(for: ValueRequest.self)
      await chain.setExhaustionPolicy(.fallback)
      await chain.registerResponse(text: "local")

      let results = try await values(3, from: client)
      #expect(results == ["local", "remote", "remote"])
      let forwarded = await fallback.requests(of: ValueRequest.self)
      #expect(forwarded.count == 2)
   }

   @Test("Fallback requires a client both at registration and on exhaustion")
   func missingFallbackClient() async throws {
      let client = StubbedWebClient()
      let chain = await client.stubChain(for: ValueRequest.self)
      await #expect(throws: StubChainError.cannotRegisterFallbackExecution) {
         try await chain.registerFallbackResponse()
      }

      await chain.setExhaustionPolicy(.fallback)
      await chain.registerResponse(text: "local")
      _ = try await client.execute(ValueRequest())
      await #expect(throws: StubChainError.missingFallbackClient) {
         _ = try await client.execute(ValueRequest())
      }
   }

   @Test("Reset clears the queue and keeps the chain's exhaustion policy")
   func reset() async throws {
      let client = StubbedWebClient()
      let chain = await client.stubChain(for: ValueRequest.self)
      await chain.setExhaustionPolicy(.throwError)
      await chain.registerResponse(text: "old", usageCount: 2)
      _ = try await client.execute(ValueRequest())
      await chain.reset()

      let error = StubbedWebClientError.cannotFindRequestExecution("\(ValueRequest.self)")
      await #expect(throws: error) {
         _ = try await client.execute(ValueRequest())
      }

      await chain.registerResponse(text: "new")
      let results = try await values(1, from: client)
      #expect(results == ["new"])
      await #expect(throws: StubChainError.exhausted) {
         _ = try await client.execute(ValueRequest())
      }
   }

   @Test("An entry with no uses never becomes the repeating last entry", arguments: [0, -1])
   func skipUnusedEntries(usageCount: Int) async throws {
      let client = StubbedWebClient()
      let chain = await client.stubChain(for: ValueRequest.self)
      await chain.registerResponse(text: "first")
      await chain.registerResponse(text: "unused", usageCount: usageCount)

      let results = try await values(3, from: client)
      #expect(results == ["first", "first", "first"])
   }

   @Test("Concurrent callers consume exactly the registered number of uses per entry")
   func concurrentCalls() async throws {
      let client = StubbedWebClient()
      let chain = await client.stubChain(for: ValueRequest.self)
      await chain.setExhaustionPolicy(.throwError)
      let labels = (0..<32).map { String($0) }
      for label in labels {
         await chain.registerResponse(text: label, usageCount: 2)
      }

      let results = try await withThrowingTaskGroup(of: String.self) { group in
         for _ in 0..<(labels.count * 2) {
            group.addTask {
               try await client.execute(ValueRequest())
            }
         }
         var values: [String] = []
         for try await value in group {
            values.append(value)
         }
         return values
      }

      #expect(results.sorted() == (labels + labels).sorted())
      await #expect(throws: StubChainError.exhausted) {
         _ = try await client.execute(ValueRequest())
      }
   }
}

@GET<String, APIError>("value")
private struct ValueRequest { }

private func values(_ count: Int, from client: StubbedWebClient) async throws -> [String] {
   var results: [String] = []
   for _ in 0..<count {
      results.append(try await client.execute(ValueRequest()))
   }
   return results
}
