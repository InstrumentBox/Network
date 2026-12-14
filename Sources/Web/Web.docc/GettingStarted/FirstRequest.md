# Send Your First Request

Fetch an article by ID, decode the JSON response, and handle an error from the server.

## Describe the Endpoint

Suppose `GET /v1/articles/42` returns `{"title":"A guide to Swift"}` on success.
For a missing article, the server returns status 404 and `{"message":"Article not found"}`.

Define a Swift type for each response body. Use `@GET` to tell the client which type to
return and which error to throw. The `@Path` property supplies the value of `:id`.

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
```

The macro generates a ``Request`` conformance. Both models use the default JSON converter.
See <doc:MacrosRequestDeclaration> for query items, headers, and request bodies.

## Configure the Client

Use `URLSessionWebClient` from `WebCore` to send requests. Set the base URL to your API's
address and reuse the client across calls.

```swift
let configuration: URLSessionWebClient.Configuration = .default
configuration.baseURL = URL(string: "https://api.example.com/v1/")
let client = URLSessionWebClient(configuration: configuration)
```

The trailing slash in `v1/` matters. With the relative path `articles/42`, the client keeps
`/v1/` in the URL. A path starting with `/` would replace it. See <doc:CreateURLRequest>.

## Send the Request

Pass a ``WebClient`` to your function so you can use a stub in tests. The return type of
`execute(_:)` follows from the request's success type.

```swift
func loadArticle(id: Int, using client: some WebClient) async throws -> Article {
   let article = try await client.execute(ArticleRequest(id: id))
   try Task.checkCancellation()
   return article
}

do {
   let article = try await loadArticle(id: 42, using: client)
   print(article.title)
} catch let error as APIError {
   print(error.message)
} catch is CancellationError {
   // The caller no longer needs the article.
} catch {
   print(error.localizedDescription)
}
```

For this request, a 2xx response decodes as `Article`. Other HTTP status codes select
`APIError`. If the body doesn't match the selected model, the decoder throws its own error.
The call can also fail before the server responds, for example if the device is offline.

`URLSessionWebClient` runs the request in a separate task. Canceling the calling task doesn't
automatically stop the transfer. The cancellation check above discards a successful result
if the calling task was canceled while waiting.

## Implement a Request by Hand

You can also implement ``Request`` directly. This version uses the same endpoint and models
but builds its own `URLRequest`. The two converters tell Swift the success and error types.

```swift
struct ManualArticleRequest: Request {
   let id: Int

   var successObjectResponseConverter: any ResponseConverter<Article> {
      JSONDecoderResponseConverter()
   }

   var errorObjectResponseConverter: any ResponseConverter<APIError> {
      JSONDecoderResponseConverter()
   }

   func toURLRequest(with baseURL: URL?) throws -> URLRequest {
      let url = try URL(path: "articles/\(id)", baseURL: baseURL)
      return URLRequest(url: url, method: .get)
   }
}
```

Use this approach when you need a custom HTTP method or control over the underlying
`URLRequest`. If several requests share an error format or decoder configuration, put
their common converter implementations in a protocol extension. See <doc:ConvertResponse>
and <doc:ValidateResponse> for more options.
