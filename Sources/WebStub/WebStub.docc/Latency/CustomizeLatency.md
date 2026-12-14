# Simulate Network Latency

Delay a response from a file to test loading indicators and cancellation.

## Choose a Delay

By default, ``StubbedWebClient`` adds no delay. Set the configuration's `latency` before
registering response files. Each file entry keeps the latency policy it receives at
registration.

```swift
import Foundation
import Web
import WebStub

func makeClient(latency: some Latency) -> StubbedWebClient {
   let configuration = StubbedWebClient.Configuration()
   configuration.latency = latency
   return StubbedWebClient(configuration: configuration)
}

let slowClient = makeClient(latency: ExactLatency(value: 2))
let variableClient = makeClient(latency: RandomLatency(range: 0.2...1.5))
```

The first client waits two seconds for each file response. The second picks a new delay
between 0.2 and 1.5 seconds each time. Both clients need a registered response as shown in
<doc:GettingStarted>.

The client waits after loading the response and before validating it. The delay also applies
to cached responses and HTTP errors. Canceling the task during the delay throws
`CancellationError`. Requests forwarded to another client skip the simulated delay.

## Vary the Delay by Request Type

Conform to ``Latency`` to choose a delay for each request. Return a nonnegative interval in
seconds that fits in a `UInt64` when converted to nanoseconds.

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
