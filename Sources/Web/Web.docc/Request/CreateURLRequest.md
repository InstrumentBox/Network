# Build a URL and an HTTP Request

Use the Foundation initializers in `Web` to resolve paths, encode query items, and build
requests with or without a body.

## Resolve a Relative Path

When your API has a common path prefix, end the base URL with `/` and start the request
path with the first segment you want to append.

```swift
import Foundation
import Web

let baseURL = URL(string: "https://api.example.com/v1/")
let articleURL = try URL(path: "articles/42", baseURL: baseURL)
```

The following examples all use the same host.

| Base URL path | Request path   | Resolved path     |
|---------------|----------------|-------------------|
| `/v1/`        | `articles/42`  | `/v1/articles/42` |
| `/v1`         | `articles/42`  | `/articles/42`    |
| `/v1/`        | `/articles/42` | `/articles/42`    |

An absolute URL such as `https://files.example.com/image.png` supplies its own host.
If Foundation can't construct the URL, the initializer throws ``URLConstructionError``.

When a value can contain a slash, encode it as a single segment before interpolating it.
For example, the following URL ends in `/articles/a%2Fb`.

```swift
let slug = try URLEncoder.encodePathSegment("a/b")
let bySlug = try URL(path: "articles/\(slug)", baseURL: baseURL)
```

A request declared with `@Path` already performs this step. Pass the original value to the
property to avoid encoding it twice.

## Add Query Items

Pass unescaped names and values in `query`. The initializer appends them to any query items
already present in the path. In this example the query becomes `sort=date&page=2&q=red%20fox`.

```swift
let searchURL = try URL(
   path: "articles?sort=date",
   baseURL: baseURL,
   query: ["q": "red fox", "page": 2]
)
```

You can pass optional values directly. The encoder skips `nil` values, including those in
arrays and nested dictionaries. An empty string still produces a query item with an empty value.

```swift
let page: Int? = 2
let tags: [String?] = ["swift", nil, "ios"]
let articlesURL = try URL(
   path: "articles",
   baseURL: baseURL,
   query: ["page": page, "tag": tags, "q": nil, "cursor": ""]
)
```

This produces `cursor=&page=2&tag%5B%5D=swift&tag%5B%5D=ios`. If there are no items left to
append, the URL keeps its original query and fragment.

By default, ``URLEncoder`` adds `[]` to array keys and writes Boolean values as `true` and
`false`. If the server expects repeated keys and numeric flags, configure an encoder for
that request.

```swift
let encoder = URLEncoder(
   arrayKeyEncoding: URLEncoder.NoBracketsArrayKeyEncoding(),
   boolEncoding: URLEncoder.NumericBoolEncoding()
)
let filteredURL = try URL(
   path: "articles",
   baseURL: baseURL,
   query: ["tag": ["swift", "ios"], "published": true],
   encoder: encoder
)
```

The resulting query is `published=1&tag=swift&tag=ios`. You can also set
`URLEncoder.arrayKeyEncoding` and `URLEncoder.boolEncoding` at startup to change the
defaults for new encoders. Set them before any concurrent code starts using the encoder.

## Choose a Method and Headers

Use a built-in ``Method`` or supply a custom one, such as `Method("PROPFIND")`.

```swift
let search = URLRequest(
   url: searchURL,
   method: .get,
   headers: ["Accept": "application/json"]
)
```

To send a body, pass a value and a converter. The initializer uses the converter's
`Content-Type` unless you set it in `headers`. Header names are case-insensitive.

```swift
let update = try URLRequest(
   url: articleURL,
   method: .patch,
   body: ["title": "A revised title"],
   converter: JSONEncoderBodyConverter()
)
```

See <doc:ConvertBody> for other encodings and <doc:Multipart> for file uploads.
