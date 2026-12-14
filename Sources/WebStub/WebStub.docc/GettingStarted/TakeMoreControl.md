# Queue Responses and Forward Requests

Simulate retries and decide what happens when a request uses the last entry in its chain.

## Simulate a Timeout and a Retry

Each call to `execute(_:)` uses one entry from the selected chain. This example simulates
two timeouts followed by a successful response. The caller decides when to retry.

```swift
import Foundation
import Testing
import Web
import WebStub

struct APIError: Error, Decodable {
   let message: String
}

@GET<String, APIError>("status")
struct StatusRequest { }

@Test func retryAfterTimeout() async throws {
   let client = StubbedWebClient()
   let chain = await client.stubChain(for: StatusRequest.self)
   await chain.registerError(URLError(.timedOut), usageCount: 2)
   await chain.registerResponse(text: "ready")

   for _ in 0..<2 {
      await #expect(throws: URLError(.timedOut)) {
         _ = try await client.execute(StatusRequest())
      }
   }
   let status = try await client.execute(StatusRequest())
   #expect(status == "ready")
}
```

Use `registerError` to throw an error directly. To test an HTTP error response, register
a status code and a body as shown in <doc:GettingStarted>.

Each entry defaults to one use. A `usageCount` of zero or less skips registration. A call
uses its place in the chain even if it throws. Concurrent calls can finish in a different
order from the one in which the chain assigned their entries.

## Decide What Happens After the Last Entry

Set `configuration.exhaustionPolicy` before creating the client, or call
`setExhaustionPolicy(_:)` on an individual chain.

| Policy        | Next call after the last entry runs out of uses                 |
|---------------|-----------------------------------------------------------------|
| `.repeatLast` | Repeat the last entry. This is the default.                     |
| `.restart`    | Start again from the first entry with its original usage count. |
| `.throwError` | Throw ``StubChainError/exhausted`` to flag an unexpected call.  |
| `.fallback`   | Forward the request to the configured fallback client.          |

For example, use `.throwError` to catch an extra retry after a successful request.

```swift
@Test func oneCallOnly() async throws {
   let client = StubbedWebClient()
   let chain = await client.stubChain(for: StatusRequest.self)
   await chain.setExhaustionPolicy(.throwError)
   await chain.registerResponse(text: "ready")

   _ = try await client.execute(StatusRequest())
   await #expect(throws: StubChainError.exhausted) {
      _ = try await client.execute(StatusRequest())
   }
}
```

Call `await chain.reset()` to clear the entries while keeping the chain and its policy.
An empty chain follows the rules for missing stubs below.

## Forward Selected Calls

Configure a fallback `WebClient` before creating your stubbed client. The configuration is
a value type, so declare it with `var` when changing the defaults. The client keeps a copy.

In this example, the first status check uses a stub, the second calls the fallback client,
and later calls use the final stub.

```swift
func makeClient(forwardingTo fallback: some WebClient) async throws -> StubbedWebClient {
   var configuration = StubbedWebClient.Configuration()
   configuration.fallbackWebClient = fallback
   let client = StubbedWebClient(configuration: configuration)
   let chain = await client.stubChain(for: StatusRequest.self)
   await chain.registerResponse(text: "starting")
   try await chain.registerFallbackResponse()
   await chain.registerResponse(text: "ready")
   return client
}
```

Without a fallback client, registering a fallback entry throws
``StubChainError/cannotRegisterFallbackExecution``. The `.fallback` policy needs a client
when the chain runs out of entries. If none is available, the call throws
``StubChainError/missingFallbackClient``.

## Handle Missing Stubs

By default, a missing or empty chain causes `execute(_:)` to throw ``StubbedWebClientError``.
To forward these requests, set `configuration.fallbackRequestsIfNoResponsesRegistered` to
`true` and supply a `fallbackWebClient` before creating the client.

This setting applies only when there's no entry to run. A malformed file or a registered
error still reaches the caller. Leave automatic fallback disabled if a test should fail
when your app makes an unexpected request.
