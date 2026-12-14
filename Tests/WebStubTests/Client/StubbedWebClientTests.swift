//
//  StubbedWebClientTests.swift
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

import NetworkTestUtils
import Testing
import WebCore
import WebStub

@Suite("Stubbed web client")
struct StubbedWebClientTests {
   private let client = StubbedWebClient()

   // MARK: - Tests

   @Test("Decodes a registered response file")
   func registerStubAndReturnObject() async throws {
      let chain = await client.stubChain(for: TestObjectRequest.self)
      try await chain.registerResponse(at: #require(Responses.testObject))

      let object = try await client.execute(TestObjectRequest())
      #expect(object == .some)
   }

   @Test("Looking up the same request type appends entries to one chain")
   func registerInTheSameChainAndReturnObject() async throws {
      try await client
         .stubChain(for: TestObjectRequest.self)
         .registerResponse(at: #require(Responses.testObject))
      try await client
         .stubChain(for: TestObjectRequest.self)
         .registerResponse(at: #require(Responses.apiError))

      let object = try await client.execute(TestObjectRequest())
      #expect(object == .some)

      await #expect(throws: APIError.testObjectNotFound) {
         _ = try await client.execute(TestObjectRequest())
      }
   }

   @Test("An explicit fallback can sit between two files when automatic fallback is off")
   func explicitFallback() async throws {
      let client = makeClientWithFallback(automatic: false)
      let chain = await client.stubChain(for: TestObjectRequest.self)
      let errorFile = try #require(Responses.apiError)
      await chain.registerResponse(at: errorFile)
      try await chain.registerFallbackResponse(usageCount: 2)
      await chain.registerResponse(at: errorFile)

      await #expect(throws: APIError.testObjectNotFound) {
         _ = try await client.execute(TestObjectRequest())
      }
      for _ in 0..<2 {
         let object = try await client.execute(TestObjectRequest())
         #expect(object == .some)
      }
      await #expect(throws: APIError.testObjectNotFound) {
         _ = try await client.execute(TestObjectRequest())
      }
   }

   @Test("Reports a missing chain")
   func chainNotFound() async throws {
      let error = StubbedWebClientError.cannotFindResponseChain("\(TestObjectRequest.self)")
      await #expect(throws: error) {
         _ = try await client.execute(TestObjectRequest())
      }
   }

   @Test("Distinguishes an empty chain from a missing one")
   func responseNotRegistered() async throws {
      _ = await client.stubChain(for: TestObjectRequest.self)
      let error = StubbedWebClientError.cannotFindRequestExecution("\(TestObjectRequest.self)")
      await #expect(throws: error) {
         _ = try await client.execute(TestObjectRequest())
      }
   }

   @Test("Forwards requests without a chain when automatic fallback is on")
   func fallbackWhenNoChain() async throws {
      let client = makeClientWithFallback(automatic: true)
      let object = try await client.execute(TestObjectRequest())
      #expect(object == .some)
   }

   @Test("Forwards requests with an empty chain when automatic fallback is on")
   func fallbackWhenNoResponse() async throws {
      let client = makeClientWithFallback(automatic: true)
      _ = await client.stubChain(for: TestObjectRequest.self)
      let object = try await client.execute(TestObjectRequest())
      #expect(object == .some)
   }
}

// MARK: -

private func makeClientWithFallback(automatic: Bool) -> StubbedWebClient {
   let session: URLSessionWebClient.Configuration = .ephemeral
   session.sessionConfiguration.protocolClasses = [TestObjectWebTestsURLProtocol.self]
   var configuration = StubbedWebClient.Configuration()
   configuration.fallbackWebClient = URLSessionWebClient(configuration: session)
   configuration.fallbackRequestsIfNoResponsesRegistered = automatic
   return StubbedWebClient(configuration: configuration)
}
