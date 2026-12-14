//
//  LatencyTests.swift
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

@Suite("Simulated delays")
struct LatencyTests {
   @Test("All local entries use the captured delay and forwarded calls skip it")
   func delays() async throws {
      let clock = SleepLog()
      let fallback = StubbedWebClient()
      await fallback.stubChain(for: Status.self).registerResponse(text: "forwarded")
      var settings = StubbedWebClient.Configuration()
      settings.latency = ExactLatency(value: 0.125)
      settings.sleep = { await clock.record($0) }
      settings.fallbackWebClient = fallback
      let client = StubbedWebClient(configuration: settings)
      settings.latency = nil
      settings.fallbackWebClient = nil

      let chain = await client.stubChain(for: Status.self)
      await chain.registerResponse(text: "inline")
      await chain.registerResponse { _ in StubResponse(text: "dynamic") }
      await chain.registerError(URLError(.timedOut))
      try await chain.registerResponse(at: #require(Responses.testObject), usageCount: 2)
      try await chain.registerFallbackResponse()

      let inline = try await client.execute(Status())
      let dynamic = try await client.execute(Status())
      #expect(inline == "inline")
      #expect(dynamic == "dynamic")
      await #expect(throws: URLError(.timedOut)) {
         _ = try await client.execute(Status())
      }
      for _ in 0..<2 {
         _ = try await client.execute(Status())
      }
      let forwarded = try await client.execute(Status())
      #expect(forwarded == "forwarded")
      #expect(await clock.delays == Array(repeating: 125_000_000, count: 5))
   }

   @Test("An invalid delay throws before the sleep function runs", arguments: [
      -1.0, Double.infinity, -Double.infinity, Double.nan, Double.greatestFiniteMagnitude,
      Double(UInt64.max) / 1_000_000_000
   ])
   func invalidDelay(seconds: Double) async throws {
      var settings = StubbedWebClient.Configuration()
      settings.latency = ExactLatency(value: seconds)
      settings.sleep = { _ in Issue.record("Unexpected sleep") }
      let client = StubbedWebClient(configuration: settings)
      await client.stubChain(for: Status.self).registerResponse(text: "ready")
      do {
         _ = try await client.execute(Status())
         Issue.record("Expected an invalid latency error")
      } catch StubbedWebClientError.invalidLatency(let value) {
         #expect(value == seconds || (value.isNaN && seconds.isNaN))
      }
   }

   @Test("A random latency policy rejects invalid bounds without sampling")
   func invalidRandomDelay() async {
      for range in [-1.0...2.0, 1.0...Double.infinity] {
         var settings = StubbedWebClient.Configuration()
         settings.latency = RandomLatency(range: range)
         settings.sleep = { _ in Issue.record("Unexpected sleep") }
         let client = StubbedWebClient(configuration: settings)
         await client.stubChain(for: Status.self).registerResponse(text: "ready")
         await #expect(throws: StubbedWebClientError.self) {
            _ = try await client.execute(Status())
         }
      }
   }

   @Test("Cancellation during a delay consumes just the reserved entry")
   func cancellation() async throws {
      let (started, signal) = AsyncStream<Void>.makeStream()
      var settings = StubbedWebClient.Configuration()
      settings.latency = ExactLatency(value: 60)
      settings.sleep = { delay in
         if case .enqueued = signal.yield() {
            signal.finish()
            try await Task.sleep(nanoseconds: delay)
         }
      }
      let client = StubbedWebClient(configuration: settings)
      let chain = await client.stubChain(for: Status.self)
      await chain.registerResponse { _ in
         Issue.record("A canceled call should stop before invoking the handler")
         return StubResponse(text: "canceled")
      }
      await chain.registerResponse(text: "next")

      let task = Task {
         defer { signal.finish() }
         return try await client.execute(Status())
      }
      for await _ in started { break }
      task.cancel()
      await #expect(throws: CancellationError.self) {
         _ = try await task.value
      }
      let next = try await client.execute(Status())
      #expect(next == "next")
   }
}

private actor SleepLog {
   private(set) var delays: [UInt64] = []

   func record(_ delay: UInt64) {
      delays.append(delay)
   }
}

@GET<String, APIError>("status")
private struct Status { }
