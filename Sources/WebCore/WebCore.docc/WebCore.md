# ``WebCore``

Send requests with `URLSession` and use each request's validator and converters to process
the response.

## Send a Request

Use the `@GET` macro from `Web` to declare the request and its response types. Pass the
request to ``URLSessionWebClient`` to fetch an article by ID.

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

func makeClient() -> URLSessionWebClient {
   let configuration: URLSessionWebClient.Configuration = .default
   configuration.baseURL = URL(string: "https://api.example.com/v1/")
   return URLSessionWebClient(configuration: configuration)
}

func loadArticle(id: Int, using client: URLSessionWebClient) async throws -> Article {
   try await client.execute(ArticleRequest(id: id))
}
```

Create the client once with `makeClient()` and reuse it across requests. Calling
`try await loadArticle(id: 42, using: client)` sends `GET https://api.example.com/v1/articles/42`.
The trailing slash in `v1/` keeps the version in the URL when resolving a relative path.

With the default validator, a 2xx response decodes to an `Article`. For other status codes,
the client decodes and throws an `APIError`. The call can also throw if the request fails
to build, the connection fails, or the response doesn't match the expected format.

## Topics

### Client Configuration

- ``URLSessionWebClient``
- ``URLSessionWebClient/Configuration``

### Request Authorization

- <doc:AuthorizeRequest>
- ``RequestAuthorizer``
- ``AuthorizationHeader``

### Server Trust and Authentication Challenges

- <doc:EvaluateServerTrust>
- ``URLAuthenticationHandler``
- ``ServerTrustURLAuthenticationHandler``
- ``ServerTrustPolicy``
- ``DefaultServerTrustPolicy``
- ``PinnedCertsServerTrustPolicy``
- ``PublicKeysServerTrustPolicy``
- ``TrustAllServerTrustPolicy``

### Two-Factor Authentication

- <doc:Handle2FAChallenge>
- ``TwoFactorAuthenticationHandler``
- ``TwoFactorAuthenticationChallenge``
- ``TwoFactorAuthenticationChallengeError``
