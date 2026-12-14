//
//  StubRoutingTests.swift
//
//  Copyright © 2026 Aleksei Zaikin.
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

@Suite("Stub routing and request history")
struct StubRoutingTests {
   @Test("The first matching predicate wins and each chain advances independently")
   func firstMatch() async throws {
      let client = StubbedWebClient()
      let general = await client.stubChain(for: ItemRequest.self)
      await general.registerResponse(text: "general")
      await general.registerResponse(text: "next general")
      let specific = await client.stubChain(for: ItemRequest.self) { $0.id == 2 }
      await specific.registerResponse(text: "two")
      await specific.registerResponse(text: "two again")
      let even = await client.stubChain(for: ItemRequest.self) { $0.id.isMultiple(of: 2) }
      await even.registerResponse(text: "even")

      var results: [String] = []
      for id in [1, 2, 4, 2, 3] {
         results.append(try await client.execute(ItemRequest(id: id)))
      }
      #expect(results == ["general", "two", "even", "two again", "next general"])
   }

   @Test("An unmatched request can use automatic fallback without consuming the matching entry")
   func unmatchedFallback() async throws {
      let fallback = StubbedWebClient()
      await fallback.stubChain(for: ItemRequest.self).registerResponse(text: "remote")
      var configuration = StubbedWebClient.Configuration()
      configuration.fallbackWebClient = fallback
      configuration.fallbackRequestsIfNoResponsesRegistered = true
      let client = StubbedWebClient(configuration: configuration)
      let chain = await client.stubChain(for: ItemRequest.self, matching: { $0.id == 7 })
      await chain.registerResponse(text: "local")
      await chain.setExhaustionPolicy(.throwError)

      let remote = try await client.execute(ItemRequest(id: 8))
      let local = try await client.execute(ItemRequest(id: 7))
      #expect(remote == "remote")
      #expect(local == "local")
      let forwarded = await fallback.requests(of: ItemRequest.self)
      #expect(forwarded.map(\.id) == [8])
      let history = await client.requests(of: ItemRequest.self)
      #expect(history.map(\.id) == [8, 7])
   }

   @Test("A matched chain's failure never falls through to the default chain")
   func matchingFailure() async throws {
      let client = StubbedWebClient()
      await client.stubChain(for: ItemRequest.self).registerResponse(text: "general")
      let chain = await client.stubChain(for: ItemRequest.self) { $0.id == 7 }
      await chain.setExhaustionPolicy(.throwError)
      await chain.registerError(URLError(.notConnectedToInternet))
      await #expect(throws: URLError(.notConnectedToInternet)) {
         _ = try await client.execute(ItemRequest(id: 7))
      }
      await #expect(throws: StubChainError.exhausted) {
         _ = try await client.execute(ItemRequest(id: 7))
      }
      await chain.reset()
      let empty = StubbedWebClientError.cannotFindRequestExecution("\(ItemRequest.self)")
      await #expect(throws: empty) {
         _ = try await client.execute(ItemRequest(id: 7))
      }
   }

   @Test("An empty matching chain takes precedence over a configured default")
   func emptyMatch() async throws {
      let client = StubbedWebClient()
      await client.stubChain(for: ItemRequest.self).registerResponse(text: "general")
      _ = await client.stubChain(for: ItemRequest.self) { $0.id == 7 }
      do {
         _ = try await client.execute(ItemRequest(id: 7))
         Issue.record("Expected the matching chain to be empty")
      } catch let error as any WebStubError {
         let expected = StubbedWebClientError.cannotFindRequestExecution("ItemRequest")
         #expect(error as? StubbedWebClientError == expected)
      }
   }

   @Test("History includes missing stubs and failures in call order and filters by request type")
   func history() async throws {
      let client = StubbedWebClient()
      let unknown = StubbedWebClientError.cannotFindResponseChain("\(ItemRequest.self)")
      await #expect(throws: unknown) {
         _ = try await client.execute(ItemRequest(id: 1))
      }
      await client.stubChain(for: Ping.self).registerResponse(statusCode: 204)
      try await client.execute(Ping())
      let chain = await client.stubChain(for: ItemRequest.self)
      await chain.registerError(URLError(.timedOut))
      await chain.registerResponse(text: "ok")
      await #expect(throws: URLError(.timedOut)) {
         _ = try await client.execute(ItemRequest(id: 2))
      }
      _ = try await client.execute(ItemRequest(id: 3))

      let history = await client.requests
      #expect(history.count == 4)
      let second = try #require(history.dropFirst().first)
      #expect(second is Ping)
      let items = await client.requests(of: ItemRequest.self)
      #expect(items.map(\.id) == [1, 2, 3])

      await client.resetHistory()
      #expect(await client.requests.isEmpty)
      let result = try await client.execute(ItemRequest(id: 4))
      #expect(result == "ok")
      let remaining = await client.requests(of: ItemRequest.self)
      #expect(remaining.map(\.id) == [4])
   }

   @Test("Reset clears history and detaches both default and predicate chains")
   func reset() async throws {
      let client = StubbedWebClient()
      let general = await client.stubChain(for: ItemRequest.self)
      let specific = await client.stubChain(for: ItemRequest.self) { $0.id == 7 }
      await general.registerResponse(text: "general")
      await specific.registerResponse(text: "specific")
      _ = try await client.execute(ItemRequest(id: 7))

      await client.reset()
      #expect(await client.requests.isEmpty)
      let missing = StubbedWebClientError.cannotFindResponseChain("\(ItemRequest.self)")
      for id in [7, 8] {
         await #expect(throws: missing) {
            _ = try await client.execute(ItemRequest(id: id))
         }
      }

      await client.stubChain(for: ItemRequest.self).registerResponse(text: "new")
      let result = try await client.execute(ItemRequest(id: 7))
      #expect(result == "new")
   }
}

@GET<String, APIError>("items/:id")
private struct ItemRequest {
   @Path let id: Int
}

@GET<Void, APIError>("ping")
private struct Ping { }
