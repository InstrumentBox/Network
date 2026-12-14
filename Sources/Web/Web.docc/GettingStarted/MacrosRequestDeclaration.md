# Declare Requests Using Macros

Use an HTTP method macro to generate a request, its URL and its response converters.

## Describe a Request

Apply `@GET` to a struct or class to generate its conformance to ``Request``. The first type
argument is the result of a successful request. The second is the error to decode and throw
when the response validator selects the error converter.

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
`Error`. Use a struct or a final class with immutable, sendable stored properties.

Other supported methods are `@CONNECT`, `@DELETE`, `@HEAD`, `@OPTIONS`, `@PATCH`, `@POST`, `@PUT`
and `@TRACE`. For a custom HTTP method, implement ``Request`` yourself.

## Choose Response Converters

The macro selects a converter for each response type. The default JSON converter requires
`Decodable`, so most API errors conform to both `Error` and `Decodable`.

Response type                                              | Generated converter
-----------------------------------------------------------|-------------------------------
`Response`                                                 | `AsIsResponseConverter`
`Foundation::Data`                                         | `DataResponseConverter`
`Void` or `()`                                             | `EmptyResponseConverter`
`String`                                                   | `StringResponseConverter`
`UIImage` on platforms with UIKit                          | `ImageResponseConverter`
Other `Decodable` types, including arrays and dictionaries | `JSONDecoderResponseConverter`

To override either converter, declare `successObjectResponseConverter` or
`errorObjectResponseConverter` directly in the request type. The macro only sees properties
inside the type declaration.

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

Put constant query items in the path. Use `@Query` for other values. An initialized or computed
`@Query` property generates a compiler remark suggesting the path for constants. The property
still contributes its value.

```swift
@GET<[Article], APIError>("articles?sort=title")
struct SearchRequest {
   @Query
   let page: Int

   @Query("q")
   let searchText: String?
}
```

Declare each parameter as a separate instance property. Both `@Query` and `@Header` use the
property name by default and omit `nil` values. Query names must be unique across the path
and the properties. For example, adding `@Query("sort")` above would duplicate `sort`.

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
The compiler diagnoses duplicate header and query names it can determine from literals and
property names. When a name depends on an expression, `toURLRequest(with:)` checks it at
runtime and throws ``RequestParameterError`` for a duplicate.

## Send a Request with a Body

Mark at most one non-optional instance property with `@Body`. Declare its type so the macro
can select `StringBodyConverter` for `String` or `JSONEncoderBodyConverter` for other
`Encodable` types.

```swift
@POST<Article, APIError>("articles")
struct CreateArticleRequest {
   @Body
   let article: Article
}
```

Alternatively, pass a converter to `@Body`. Its input type must match the property type.
For example, send the bytes of a file directly with a specific content type.

```swift
@POST<Void, APIError>("files")
struct UploadFileRequest {
   @Body(DataBodyConverter(contentType: "application/octet-stream"))
   let file: Foundation::Data
}
```
