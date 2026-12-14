# Encode a Request Body

Choose a body converter that produces the bytes and media type your server expects.

## Send JSON

A ``BodyConverter`` encodes a Swift value as `Data` and supplies the default `Content-Type`.
If you set this header yourself, the request uses your value. The converter still encodes
the body, so choose a media type that matches the encoded bytes.

Suppose your API expects a field named `display_name`. Configure a `JSONEncoder` to convert
the Swift property name `displayName` to snake case.

```swift
import Foundation
import Web

struct Profile: Encodable, Sendable {
   let displayName: String
}

func updateProfile(_ profile: Profile, at url: URL) throws -> URLRequest {
   let encoder = JSONEncoder()
   encoder.keyEncodingStrategy = .convertToSnakeCase
   return try URLRequest(
      url: url,
      method: .put,
      body: profile,
      converter: JSONEncoderBodyConverter(encoder: encoder)
   )
}
```

Passing `Profile(displayName: "Ana")` sends `{"display_name":"Ana"}` with the media type
`application/json`. If encoding fails, the initializer throws the encoder's error.

## Choose a Converter

Use the same converters when you declare a request with `@Body` or build a `URLRequest` by hand.

| Input                                | Converter                            |
|--------------------------------------|--------------------------------------|
| An `Encodable` value for a JSON API  | ``JSONEncoderBodyConverter``         |
| A JSON array or dictionary           | ``JSONSerializationBodyConverter``   |
| An `Encodable` value for a plist     | ``PropertyListEncoderBodyConverter`` |
| Plain text                           | ``StringBodyConverter``              |
| Bytes with a known media type        | ``DataBodyConverter``                |
| URL-encoded form fields              | ``URLEncoderBodyConverter``          |
| A list of parts, such as form fields | ``MultipartBodyConverter``           |

On platforms with UIKit, use `JPEGImageBodyConverter` or `PNGImageBodyConverter` to encode a
`UIImage`. To upload a file alongside other fields, see <doc:Multipart>.

``URLEncoderBodyConverter`` follows the same rules as URL queries. It skips `nil` fields and
keeps empty strings. If every field is omitted, the encoded body is empty.

## Write a Custom Converter

If an endpoint expects one JSON record per line, encode each record separately and append a
newline. The parameter type of `convert(_:)` determines which values the converter accepts.

```swift
struct ProfileBatchConverter: BodyConverter {
   let contentType = "application/x-ndjson"

   func convert(_ body: [Profile]) throws -> Data {
      let encoder = JSONEncoder()
      encoder.keyEncodingStrategy = .convertToSnakeCase
      var data = Data()
      for profile in body {
         data.append(try encoder.encode(profile))
         data.append(0x0A)
      }
      return data
   }
}

struct APIError: Error, Decodable {
   let message: String
}

@POST<Void, APIError>("profiles/batch")
struct UploadProfiles {
   @Body(ProfileBatchConverter())
   let profiles: [Profile]
}
```

For more ways to configure `@Body`, see <doc:MacrosRequestDeclaration>.
