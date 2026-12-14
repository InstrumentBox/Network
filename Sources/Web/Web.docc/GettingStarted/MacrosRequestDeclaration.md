# Declare Requests Using Macros

Declare an endpoint with an HTTP method macro and use properties to supply its parameters.

## Describe a Request

Apply `@GET` to a struct or class to generate its ``Request`` conformance. In this example,
the client decodes a successful response as an array of articles. If the validator selects
the error converter, the client decodes and throws an `APIError`.

```swift
import Foundation
import Web

struct Article: Codable, Sendable {
   let title: String
}

struct APIError: Error, Decodable {
   let message: String
}

@GET<[Article], APIError>("articles")
struct ArticlesRequest { }
```

The request and its success type must conform to `Sendable`. The error type must conform to
`Error`. A struct or a final class with immutable, sendable stored properties works well.

Choose one method per request. The other methods are `@CONNECT`, `@DELETE`, `@HEAD`, `@OPTIONS`,
`@PATCH`, `@POST`, `@PUT`, and `@TRACE`. For a custom HTTP method, implement ``Request`` yourself.

## Choose Response Converters

The macro chooses a converter from the type name in the declaration. The default JSON
converter requires `Decodable`, so most API errors conform to both `Error` and `Decodable`.

Response type                                              | Generated converter
-----------------------------------------------------------|-------------------------------
`Response`                                                 | `AsIsResponseConverter`
`Foundation::Data`                                         | `DataResponseConverter`
`Void` or `()`                                             | `EmptyResponseConverter`
`String`                                                   | `StringResponseConverter`
An integer, `Float16`, `Float`, `Double`, or `CGFloat`     | `NumberResponseConverter`
`UIImage` on platforms with UIKit                          | `ImageResponseConverter`
Other `Decodable` types, including arrays and dictionaries | `JSONDecoderResponseConverter`

Numeric types in the table expect one binary value in the platform's native byte order.
If the server sends a JSON number, supply a `JSONDecoderResponseConverter` explicitly.
`Decimal`, `Int?`, and collections such as `[Double]` still use the JSON decoder.
See <doc:ConvertResponse> for examples.

To override either converter, declare `successObjectResponseConverter` or
`errorObjectResponseConverter` inside the request type. The macro can't see properties in
extensions. Here the server sends the featured article as a property list and errors as JSON.

```swift
@GET<Article, APIError>("featured")
struct FeaturedArticleRequest {
   var successObjectResponseConverter: any ResponseConverter<Article> {
      PropertyListDecoderResponseConverter()
   }
}
```

## Substitute Path Segments

Use a string literal for a path with placeholders. Each placeholder occupies a whole path
segment, begins with `:` and matches exactly one non-optional `@Path` property. Each name
can appear only once. Use `@Path("name")` to specify a different name with a string literal.

```swift
@GET<Article, APIError>("authors/:author_id/articles/:slug")
struct ArticleRequest {
   @Path("author_id")
   let authorID: Int

   @Path
   let slug: String
}
```

Pass each value without percent encoding. For example, `ArticleRequest(authorID: 7, slug: "a/b")`
produces `authors/7/articles/a%2Fb`. If the value is empty, `toURLRequest(with:)` throws
``URLEncoderError``. Substitution leaves the query and fragment untouched. Paths without
`@Path` properties can use interpolation.

## Define Query Items

Put constant query items in the path and use `@Query` for values that vary with each call.
Here, every request sorts by title. The caller chooses the page and an optional search term.

```swift
@GET<[Article], APIError>("articles?sort=title")
struct SearchRequest {
   @Query
   let page: Int

   @Query("q")
   let searchText: String?
}
```

For example, `SearchRequest(page: 2, searchText: nil)` produces `articles?sort=title&page=2`.
Both `@Query` and `@Header` use the property name by default and omit `nil` values. Declare
each parameter as a separate instance property.

If a query property has an initializer or a getter, the macro still includes its value.
The compiler suggests moving constant values into the path.

## Define Headers

Use one `@Headers` attribute on the request type for shared or constant headers. Use `@Header`
on a stored `String` or `String?` property without an initializer or accessors.

```swift
@GET<[Article], APIError>("articles")
@Headers(["Accept": "application/json"])
struct LocalizedArticlesRequest {
   @Header("Accept-Language")
   let language: String?
}
```

Header names are case-insensitive. Adding `@Header("accept")` here would duplicate `Accept`.
If you use the default authorization check in `WebCore`, add `@SkippedAuthorization` to the
request type to skip the authorizer for a public endpoint.

## Send a Request with a Body

Mark at most one instance property with `@Body`. Declare its type so the macro
can select `StringBodyConverter` for `String` or `JSONEncoderBodyConverter` for other
`Encodable` types.

```swift
@POST<Article, APIError>("articles")
struct CreateArticleRequest {
   @Body
   let article: Article
}
```

If you set `Content-Type` with `@Header` or `@Headers`, your value takes precedence over the
converter's default, regardless of how you capitalize the header name.

If the endpoint also accepts requests without a body, write the optional type explicitly
as `T?` or `Optional<T>`. The macro can't see an optional hidden behind a type alias.
For example, an export can use the server's defaults or include a list of article IDs.

```swift
@POST<Void, APIError>("articles/export")
struct ExportArticlesRequest {
   @Body
   let articleIDs: [Int]?
}
```

With `articleIDs: nil`, the request has no body. The macro skips the converter, so it adds
no `Content-Type` header. Any headers you set with `@Header` or `@Headers` stay in place.
With `articleIDs: []`, the request sends the JSON array `[]` with `Content-Type: application/json`.

You can also pass a converter to `@Body`. For an optional property, the converter receives
the unwrapped value. Here, `DataBodyConverter` accepts `Data` even though `file` is optional.

```swift
@POST<Void, APIError>("files")
struct UploadFileRequest {
   @Body(DataBodyConverter(contentType: "application/octet-stream"))
   let file: Foundation::Data?
}
```

## Resolve Parameter Errors

Each query name must be unique across the path and the `@Query` properties. Likewise, each
header name must be unique across `@Headers` and the `@Header` properties.

The compiler can check string literals and property names. For example, adding a second
`@Body` produces a diagnostic with a Fix-it to remove the extra attribute. If a path contains
`:id` and the request has an unmarked `let id: Int`, Xcode can insert `@Path` for you.

When a name comes from an expression such as `@Query(Keys.page)`, the macro can't determine
its value at compile time. The generated `toURLRequest(with:)` checks for duplicates before
sending the request. It throws ``RequestParameterError/duplicateQueryItem(_:)`` for a repeated
query name or ``RequestParameterError/duplicateHeader(_:)`` for a repeated header name.
