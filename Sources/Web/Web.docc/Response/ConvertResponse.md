# Decode a Response

Turn an HTTP response into the value your caller expects or an error it can handle.

## Choose a Converter

Each ``Request`` provides two converters. The client returns the value from
`successObjectResponseConverter` or throws the error from `errorObjectResponseConverter`.
If conversion fails, the caller receives the conversion error.

See <doc:ValidateResponse> to learn how the client selects a converter.

| Result                                       | Converter                                |
|----------------------------------------------|------------------------------------------|
| The full response, including its headers     | ``AsIsResponseConverter``                |
| The body as `Data`                           | ``DataResponseConverter``                |
| Plain text, decoded as UTF-8 by default      | ``StringResponseConverter``              |
| One binary integer or floating-point value   | ``NumberResponseConverter``              |
| A `Decodable` value from JSON                | ``JSONDecoderResponseConverter``         |
| A JSON value parsed with `JSONSerialization` | ``JSONSerializationResponseConverter``   |
| A `Decodable` value from a property list     | ``PropertyListDecoderResponseConverter`` |
| `Void`, ignoring the body                    | ``EmptyResponseConverter``               |

On platforms with UIKit, `ImageResponseConverter` can also decode a `UIImage`.

For a plain text response such as `ready`, use ``StringResponseConverter``. If the server
returns the JSON string `"ready"`, use `JSONDecoderResponseConverter<String>` to remove the
quotes and interpret JSON escapes.

## Read a Binary Number

Use ``NumberResponseConverter`` when the entire response body contains one binary number.
For example, an endpoint might return a count as four bytes. Declaring the result as
`UInt32` selects the number converter with the platform's native byte order.

```swift
import Foundation
import Web

struct APIError: Error, Decodable {
   let message: String
}

@GET<UInt32, APIError>("articles/count")
struct ArticleCountRequest { }
```

Use a fixed-width type to match the server's format. The sizes of `Int`, `UInt`, and `CGFloat`
depend on the platform. If the body is shorter or longer than the target type, the converter
throws ``NumberResponseConverterError/invalidBodySize(expected:actual:)``.

When the server specifies a byte order, pass `.bigEndian` or `.littleEndian` explicitly.
For example, the following request reads the bytes `00 00 00 2A` as `42` on any platform.

```swift
@GET<UInt32, APIError>("articles/count")
struct BigEndianCountRequest {
   var successObjectResponseConverter: any ResponseConverter<UInt32> {
      NumberResponseConverter(byteOrder: .bigEndian)
   }
}
```

If the server sends the JSON number `42`, the body contains the two bytes `34 32` in UTF-8.
Use `JSONDecoderResponseConverter<UInt32>()` for that response. The number converter always
interprets the bytes as binary data, even when the response declares `application/json`.

## Configure the JSON Decoder

The HTTP method macros choose converters from the request's success and error types. You can
override either converter by declaring the corresponding property in the request itself.

For example, a server might send an article's publication date as an ISO 8601 string. Configure
the success decoder to read that date and keep the default JSON decoder for API errors.

```swift
struct Article: Decodable, Sendable {
   let title: String
   let publishedAt: Date
}

@GET<Article, APIError>("articles/:id")
struct GetArticle {
   @Path let id: Int

   var successObjectResponseConverter: any ResponseConverter<Article> {
      let decoder = JSONDecoder()
      decoder.dateDecodingStrategy = .iso8601
      return JSONDecoderResponseConverter(decoder: decoder)
   }
}
```

## Read a Value from a Header

A ``ResponseConverter`` receives the entire ``Response``. For example, an upload endpoint
might return a resource URL in the `Location` header and leave the body empty.

```swift
enum UploadError: Error {
   case missingLocation
}

struct LocationConverter: ResponseConverter {
   func convert(_ response: Response) throws -> URL {
      guard
         let location = response.headers.first(where: {
            $0.key.caseInsensitiveCompare("Location") == .orderedSame
         })?.value,
         !location.isEmpty,
         let url = URL(string: location, relativeTo: response.request.url)
      else {
         throw UploadError.missingLocation
      }
      return url.absoluteURL
   }
}

@POST<URL, APIError>("files")
struct UploadFile {
   @Body(DataBodyConverter(contentType: "application/octet-stream"))
   let file: Data

   var successObjectResponseConverter: any ResponseConverter<URL> {
      LocationConverter()
   }
}
```
