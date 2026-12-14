# Test a Request with a Stubbed Response

Give your request a known response and check the value your app receives.

## Return JSON from a Test

Add `Web` and `WebStub` to your test target. In this Swift Testing example, the client uses
the request's JSON decoder to turn a stubbed response into an `Article`.

```swift
import Foundation
import Testing
import Web
import WebStub

struct Article: Codable, Sendable {
   let title: String
}

struct APIError: Error, Decodable {
   let message: String
}

@GET<Article, APIError>("articles/:id")
struct ArticleRequest {
   @Path let id: Int
}

@Test func loadArticle() async throws {
   let client = StubbedWebClient()
   let chain = await client.stubChain(for: ArticleRequest.self)
   await chain.registerResponse(json: Article(title: "A guide to Swift"))

   let article = try await client.execute(ArticleRequest(id: 7))
   #expect(article.title == "A guide to Swift")
}
```

The default chain applies to every `ArticleRequest`, regardless of its `id`. To return
a different response for a particular ID, see <doc:MatchingRequests>.

## Choose a Response Body

By default, `registerResponse` uses status 200. Choose the body that matches the request's
converter. For example, use `text: "ready"` for plain text or `json: "ready"` for a JSON
string with quotation marks.

| Call                                         | Response                             |
|----------------------------------------------|--------------------------------------|
| `registerResponse(json: ["count": 3])`       | A JSON object                        |
| `registerResponse(text: "ready")`            | UTF-8 text                           |
| `registerResponse(body: Data([0, 255]))`     | The two bytes `0x00` and `0xFF`      |
| `registerResponse(statusCode: 204)`          | An empty body                        |

The JSON and text overloads set `Content-Type` to `application/json` and `text/plain`,
respectively. You can override the media type in `headers`. The chain encodes a JSON value
once when you register it. If encoding fails, the client throws that error when the entry
runs. To catch an encoding error during setup, create a response with
`let response = try StubResponse(json: value)` and call `await chain.registerResponse(response)`.

Use a 404 with a JSON error body to test how the client validates the status and decodes
an API error.

```swift
@Test func missingArticle() async throws {
   let client = StubbedWebClient()
   let chain = await client.stubChain(for: ArticleRequest.self)
   await chain.registerResponse(
      statusCode: 404,
      headers: ["X-Request-ID": "test-42"],
      json: ["message": "Article not found"]
   )

   await #expect(throws: APIError.self) {
      _ = try await client.execute(ArticleRequest(id: 42))
   }
}
```

For a transport error such as a timeout, use `registerError(_:usageCount:)`.
See <doc:TakeMoreControl> for a retry example.

## Load a Response from a File

For a large body or a response shared across tests, add `Article.response` to your test
target's resources.

```text
200
Content-Type: application/json
Location: https://api.example.com/articles/7

{
   "title": "A guide to Swift"
}
```

Put the numeric status code on the first line and each header on its own line. Use UTF-8
and either LF or CRLF line endings for this part of the file. The first colon separates
the header name from its value, so a value can contain a URL. If a field appears more
than once, the last value wins. Header names are case-insensitive.

Leave a blank line before the body, even if there are no headers. Everything after that
line becomes the body, byte for byte, including any trailing newline. For an empty response,
a status code alone is enough.

```swift
private final class TestBundleToken { }

@Test func loadArticleFromFile() async throws {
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

Each entry caches the parsed status, headers, and body after the first successful read.
The client pairs them with the current request on every call. To reload a file after
editing it, reset the chain and register the file again.

If the status line or a header is malformed, ``ResponseFileError`` identifies the file URL,
line number, and underlying ``ResponseParserError``.
