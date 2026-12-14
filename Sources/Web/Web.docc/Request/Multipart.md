# Upload Files with a Multipart Request

Send a file and a text field in one request, with a separate content type for each part.

## Build a Multipart Form

Use one ``FormData`` value per field. Each field has a name, a value and a converter that
encodes the value. For a file upload, pass the filename the server should see.

The example below sends a caption and a JPEG file. The image is already encoded, so
``DataBodyConverter`` passes the bytes through unchanged.

```swift
import Foundation
import Web

func uploadPhoto(_ jpeg: Data, caption: String, to url: URL) throws -> URLRequest {
   let parts: [any BodyPart] = [
      try FormData(
         name: "caption",
         body: caption,
         converter: StringBodyConverter()
      ),
      try FormData(
         name: "photo",
         fileName: "photo.jpg",
         body: jpeg,
         converter: DataBodyConverter(contentType: "image/jpeg")
      )
   ]

   return try URLRequest(
      url: url,
      method: .post,
      body: parts,
      converter: MultipartBodyConverter()
   )
}
```

``MultipartBodyConverter`` builds the entire body in memory and generates a boundary to
separate the parts. Let the converter supply the request's `Content-Type` header so the
boundary in the header matches the one in the body. The default media type is
`multipart/form-data`.

If you use a request macro, declare the body as `[any BodyPart]` and annotate it with
`@Body(MultipartBodyConverter())`.

## Customize a Part

For extra headers on a form field, pass a dictionary to the `headers` parameter of
``FormData``. The field already includes `Content-Disposition` and `Content-Type`.

For other multipart formats, such as `multipart/mixed`, you can implement ``BodyPart``
yourself. Return the part's headers, a blank line and the content. Use a carriage return
and line feed (`\r\n`) to end each header line. The converter adds the boundaries and the
line break after the part.

```swift
struct PlainTextPart: BodyPart {
   let text: String

   func toBodyPartData() throws -> Data {
      let headers = "Content-Type: text/plain; charset=utf-8\r\n\r\n"
      return Data((headers + text).utf8)
   }
}

func makeMessage(_ lines: [String], at url: URL) throws -> URLRequest {
   let parts: [any BodyPart] = lines.map { PlainTextPart(text: $0) }
   return try URLRequest(
      url: url,
      method: .post,
      body: parts,
      converter: MultipartBodyConverter(contentTypeKind: .mixed)
   )
}
```

The converter also supports `multipart/alternative` and `multipart/related` through
``MultipartBodyConverter/ContentTypeKind``.
