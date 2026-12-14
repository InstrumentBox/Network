# Simulate Network Latency

Delay a stubbed response to test loading indicators and cancellation.

## Choose a Delay

By default, ``StubbedWebClient`` adds no delay. Set the configuration's `latency` before
creating the client. Specify the delay in seconds.

```swift
import Foundation
import Testing
import Web
import WebStub

func makeClient(latency: some Latency) -> StubbedWebClient {
   var configuration = StubbedWebClient.Configuration()
   configuration.latency = latency
   return StubbedWebClient(configuration: configuration)
}

let slowClient = makeClient(latency: ExactLatency(value: 2))
let variableClient = makeClient(latency: RandomLatency(range: 0.2...1.5))
```

The first client waits two seconds per call. The second picks a delay between 0.2 and
1.5 seconds each time. Register responses as shown in <doc:GettingStarted>.

The client waits before serving a local response, reading a file, calling a closure, or
throwing a registered error. Canceling a task during the default sleep throws
`CancellationError`. Requests forwarded to another client skip the simulated delay.

## Vary the Delay by Request Type

Conform to ``Latency`` to choose a delay for each request. For example, a large download
might take longer than a status check.

```swift
struct SelectiveLatency<SlowRequest: Request>: Latency {
   func value(for request: some Request) -> TimeInterval {
      request is SlowRequest ? 2 : 0
   }
}
```

For the request in <doc:GettingStarted>, pass `SelectiveLatency<ArticleRequest>()` to
`makeClient(latency:)`. The client waits two seconds for articles and adds no delay to
other requests.

Return a finite, nonnegative interval that fits in a `UInt64` when converted to nanoseconds.
An invalid delay throws ``StubbedWebClientError/invalidLatency(_:)``.

## Test the Delay Without Waiting

Replace `sleep` with a closure that checks the requested delay and returns immediately.
The closure receives nanoseconds, so a quarter of a second is `250_000_000`.

```swift
struct APIError: Error, Decodable {
   let message: String
}

@GET<String, APIError>("status")
struct StatusRequest { }

private actor DelayRecorder {
   private(set) var delays: [UInt64] = []

   func record(_ nanoseconds: UInt64) {
      delays.append(nanoseconds)
   }
}

@Test func statusDelay() async throws {
   let recorder = DelayRecorder()
   var configuration = StubbedWebClient.Configuration()
   configuration.latency = ExactLatency(value: 0.25)
   configuration.sleep = { nanoseconds in
      await recorder.record(nanoseconds)
   }

   let client = StubbedWebClient(configuration: configuration)
   let chain = await client.stubChain(for: StatusRequest.self)
   await chain.registerResponse(text: "ready")
   let status = try await client.execute(StatusRequest())
   #expect(status == "ready")
   #expect(await recorder.delays == [250_000_000])
}
```
