# Match Requests and Inspect Call History

Use request properties to select a response and verify the calls your app made.

## Match a Request by ID

Create a default chain for a request type and add a separate chain for a particular ID.
Here, article 42 has its own title. Every other article uses the default chain.

```swift
import Foundation
import Testing
import Web
import WebStub

struct APIError: Error, Decodable {
   let message: String
}

@GET<String, APIError>("articles/:id/title")
struct TitleRequest {
   @Path let id: Int
}

@Test func articleTitles() async throws {
   let client = StubbedWebClient()
   let titles = await client.stubChain(for: TitleRequest.self)
   await titles.registerResponse(text: "Untitled")

   let featured = await client.stubChain(for: TitleRequest.self) { $0.id == 42 }
   await featured.registerResponse(text: "A guide to Swift")

   let first = try await client.execute(TitleRequest(id: 42))
   let second = try await client.execute(TitleRequest(id: 7))
   #expect(first == "A guide to Swift")
   #expect(second == "Untitled")

   let requests = await client.requests(of: TitleRequest.self)
   #expect(requests.map(\.id) == [42, 7])
}
```

Each call to `stubChain(for:matching:)` creates a new chain. The client checks predicates in
registration order and uses the first match, even if that chain is empty. Put specific rules
before broader ones. If no predicate matches, the client looks for the default chain for
that request type.

## Build a Response from the Request

Use a closure when the response depends on a request property. Specify the request type
in the closure so you can access its properties directly.

```swift
@Test func customTitle() async throws {
   let client = StubbedWebClient()
   let chain = await client.stubChain(for: TitleRequest.self)
   await chain.registerResponse { (request: TitleRequest) in
      StubResponse(text: "Article \(request.id)")
   }

   let title = try await client.execute(TitleRequest(id: 7))
   #expect(title == "Article 7")
}
```

To inspect the HTTP method, URL, headers, or encoded body, accept a `URLRequest` in the
closure. The stubbed client passes `nil` as the base URL when building a local request.
For example, a test can check that the ID appears in the correct path segment.

```swift
@Test func titlePath() async throws {
   let client = StubbedWebClient()
   let chain = await client.stubChain(for: TitleRequest.self)
   await chain.registerResponse { (request: URLRequest) in
      let url = try #require(request.url)
      #expect(request.httpMethod == "GET")
      #expect(url.relativeString == "articles/42/title")
      return StubResponse(text: "Title for \(url.relativeString)")
   }

   let title = try await client.execute(TitleRequest(id: 42))
   #expect(title == "Title for articles/42/title")
}
```

Both forms of the closure can suspend, return a ``StubResponse``, or throw an error. Use
`try StubResponse(json: value)` when the request expects JSON. If the closure expects a
different request type, the client throws
``StubChainError/requestTypeMismatch(expected:received:)`` when it executes the entry.

## Review the Calls

Use `await client.requests(of: TitleRequest.self)` to inspect the original Swift values.
For a sequence involving several request types, `await client.requests` returns the
complete history in the order the client received the requests. This includes attempts
that failed or went to a fallback client.

Call `await client.resetHistory()` to clear the history while keeping the registered
responses and each chain's current position. To start over, call `await client.reset()`.
This clears the history and removes all chains from the client. Obtain new chains from
the client before registering more responses.
