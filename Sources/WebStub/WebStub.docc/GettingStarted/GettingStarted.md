# Test a Request with a Response File

Load a response from your test bundle and check the value your app receives.

## Create a Response File

Add a file named `Article.response` to your test target's resources. Save it as UTF-8 with
Unix line endings (LF).

```text
200
Content-Type: application/json

{
   "title": "A guide to Swift"
}
```

Put the numeric status code on the first line. Each optional header goes on a separate line
and must contain exactly one colon. Leave a blank line before the body, even if you omit the
headers. For a response without headers or a body, a status code alone is enough.

The parser adds a line feed after each line of the body, including the last one. Keep this in
mind if your test compares strings or raw bytes.

## Register the File and Run the Test

Add `Web` and `WebStub` to your test target. This Swift Testing example uses a class from the
Xcode test bundle to locate the resource.

```swift
import Foundation
import Testing
import Web
import WebStub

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

private final class TestBundleToken { }

@Test func loadArticle() async throws {
   let bundle = Bundle(for: TestBundleToken.self)
   let file = try #require(bundle.url(forResource: "Article", withExtension: "response"))
   let client = StubbedWebClient()
   let chain = await client.stubChain(for: ArticleRequest.self)
   await chain.registerResponse(at: file)

   let article = try await client.execute(ArticleRequest(id: 7))
   #expect(article.title == "A guide to Swift")
}
```

In a Swift package, declare the file in the test target's `resources` array and use
`Bundle.module` in place of `Bundle(for: TestBundleToken.self)`.

The client selects a chain by request type. An `ArticleRequest` with a different `id` uses
the same chain. For a file entry, the client builds the request with a `nil` base URL and
processes the response using the request's validator and converters. For example, if the file
contains a `404` status code and the body `{"message": "Article not found"}`, `execute(_:)`
throws `APIError`.

The client caches the first response it parses for each entry, including the original
`URLRequest`. To load an edited file or capture a different request, reset the chain and
register the file again. See <doc:TakeMoreControl>.
