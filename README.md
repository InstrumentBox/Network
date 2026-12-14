# Network

[![Swift 6.3+][swift-badge]][swift] [![Swift Package Manager][spm-badge]][spm]
[![MIT license][license-badge]](LICENSE)

Network is a Swift package for making HTTP requests with `async` and `await`. Define a request
once and use the same type to call your API or simulate responses in tests.

- [Web][web] provides request macros, body encoders, response validators, and decoders.
- [WebCore][core] sends requests through `URLSession`. It supports authorization, two-factor
  authentication, and certificate and public key pinning.
- [WebStub][stub] serves responses from Swift values, files, or closures. You can simulate
  timeouts, replay a sequence of responses, and check which requests your app made.

## Installation

The current branch requires Swift 6.3 or later and supports iOS 15, macOS 12, Mac Catalyst 15,
tvOS 15, watchOS 8, visionOS 1, and later versions of each platform.

In Xcode, choose **File → Add Package Dependencies…** and enter
`https://github.com/InstrumentBox/Network`. Select the `main` branch for the APIs described
here. Add `Web` and `WebCore` to your app target and `WebStub` to targets that use stubs.

See the [installation guide][installation] for a complete `Package.swift` example.

## Fetch an Article

With `@GET<Article, APIError>`, the client decodes a successful response as an `Article`.
For an HTTP error, it decodes and throws an `APIError`. Both models expect JSON.

```swift
import Foundation
import Web
import WebCore

struct Article: Decodable, Sendable {
   let title: String
}

struct APIError: Error, Decodable {
   let message: String
}

@GET<Article, APIError>("articles/:id")
struct ArticleRequest {
   @Path let id: Int
}

func fetchArticle(id: Int, using client: some WebClient) async throws -> Article {
   try await client.execute(ArticleRequest(id: id))
}

let configuration: URLSessionWebClient.Configuration = .default
configuration.baseURL = URL(string: "https://api.example.com/v1/")
let client = URLSessionWebClient(configuration: configuration)
let article = try await fetchArticle(id: 42, using: client)
print(article.title)
```

This sends `GET /v1/articles/42`. Replace the example URL and models with your API's URL
and JSON fields.

## Test the Same Request

Pass a `StubbedWebClient` to `fetchArticle` in your test. The request uses its usual JSON
decoder, and you can check which article the caller requested.

```swift
import WebStub

let stub = StubbedWebClient()
let chain = await stub.stubChain(for: ArticleRequest.self)
await chain.registerResponse(json: ["title": "A guide to Swift"])

let result = try await fetchArticle(id: 42, using: stub)
let requests = await stub.requests(of: ArticleRequest.self)
assert(result.title == "A guide to Swift")
assert(requests.map(\.id) == [42])
```

## Guides

- [Send a request and handle errors][first-request]
- [Use macros for paths, queries, headers, and request bodies][macros]
- [Authorize requests][auth]
- [Test with Swift values and response files][fixtures]
- [Match requests and inspect call history][matching]
- [Simulate retries and configure fallback][chains]

[swift]: https://www.swift.org/
[swift-badge]: https://img.shields.io/badge/Swift-6.3%2B-F48041.svg
[spm]: https://www.swift.org/package-manager/
[spm-badge]: https://img.shields.io/badge/Swift_Package_Manager-compatible-4BC51D.svg
[license-badge]: https://img.shields.io/badge/License-MIT-lightgray.svg
[web]: https://instrument-box-network-web-docs.netlify.app/documentation/web/
[core]: https://instrument-box-network-web-core-docs.netlify.app/documentation/webcore/
[stub]: https://instrument-box-network-web-stub-docs.netlify.app/documentation/webstub/
[installation]: Sources/Web/Web.docc/GettingStarted/Installation.md
[first-request]: Sources/Web/Web.docc/GettingStarted/FirstRequest.md
[macros]: Sources/Web/Web.docc/GettingStarted/MacrosRequestDeclaration.md
[auth]: Sources/WebCore/WebCore.docc/Request/AuthorizeRequest.md
[fixtures]: Sources/WebStub/WebStub.docc/GettingStarted/GettingStarted.md
[matching]: Sources/WebStub/WebStub.docc/GettingStarted/MatchingRequests.md
[chains]: Sources/WebStub/WebStub.docc/GettingStarted/TakeMoreControl.md
