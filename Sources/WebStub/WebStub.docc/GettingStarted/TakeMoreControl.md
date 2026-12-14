# Queue Responses and Forward Requests

Choose what happens on each call, including when to hand a request to another client.

## Queue Responses for One Request Type

Suppose your app retries failed requests. Use the same error response for the first two
attempts, return a success response on the third, and forward later requests to another
`WebClient`.

```swift
import Foundation
import Web
import WebStub

func makeRetryClient(
   for requestType: (some Request).Type,
   failure: URL,
   success: URL,
   fallback: some WebClient
) async throws -> StubbedWebClient {
   let configuration = StubbedWebClient.Configuration()
   configuration.fallbackWebClient = fallback
   let client = StubbedWebClient(configuration: configuration)

   let chain = await client.stubChain(for: requestType)
   await chain.registerResponse(at: failure, usageCount: 2)
   await chain.registerResponse(at: success)
   try await chain.registerFallbackResponse()
   return client
}
```

Pass the request type, such as `ArticleRequest.self` from <doc:GettingStarted>, the two file
URLs, and a fallback client. For sequential calls, the chain uses the entries in this order.

| Call             | Response                                     |
| ---------------- | -------------------------------------------- |
| First and second | The file at `failure`                        |
| Third            | The file at `success`                        |
| Fourth and later | The result of calling `fallback.execute(_:)` |

Each call counts as a use, even if it throws. The caller decides when to retry. The final
entry repeats until you append another entry or call `await chain.reset()`. Resetting removes
all entries while keeping the chain registered for that request type.

To register a fallback entry, set `fallbackWebClient` before you create the client. Otherwise,
`registerFallbackResponse(usageCount:)` throws
``StubChainError/cannotRegisterFallbackExecution``.

## Forward Requests Without a Stub

By default, the client throws ``StubbedWebClientError`` if the request type has no chain or its
chain is empty. If you want those requests to reach another client, enable automatic fallback.

```swift
func makeClient(forwardingTo fallback: some WebClient) -> StubbedWebClient {
   let configuration = StubbedWebClient.Configuration()
   configuration.fallbackWebClient = fallback
   configuration.fallbackRequestsIfNoResponsesRegistered = true
   return StubbedWebClient(configuration: configuration)
}
```

Automatic fallback applies only when there's no entry to run. If a registered file is missing
or malformed, the client propagates the error. Leave automatic fallback disabled in tests that
must catch unexpected requests.
