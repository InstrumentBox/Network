# ``Web``

Describe HTTP requests in Swift and choose how to encode their bodies, validate responses,
and decode results.

## Overview

A ``Request`` describes one operation, including the value you expect and the error the
server can return. A ``WebClient`` executes it. Use `URLSessionWebClient` from `WebCore` to
send requests to your server or `StubbedWebClient` from `WebStub` to test the same requests
with simulated responses and errors.

Start with <doc:FirstRequest> to fetch and decode an article. For endpoints that need a
custom HTTP method or URL, you can build the `URLRequest` yourself.

## Topics

### Getting Started

- <doc:Installation>
- <doc:FirstRequest>
- <doc:MacrosRequestDeclaration>
- ``Request``
- ``WebClient``
- ``Response``

### HTTP Method Macros

- ``GET(_:)``
- ``POST(_:)``
- ``PUT(_:)``
- ``PATCH(_:)``
- ``DELETE(_:)``
- ``HEAD(_:)``
- ``OPTIONS(_:)``
- ``CONNECT(_:)``
- ``TRACE(_:)``

### Request Parameters and Authorization

- ``Path()``
- ``Path(_:)``
- ``Query()``
- ``Query(_:)``
- ``Headers(_:)``
- ``Header()``
- ``Header(_:)``
- ``Body()``
- ``Body(_:)``
- ``RequestParameterError``
- ``SkippedAuthorization()``
- ``NonAuthorizableRequest``

### URL and Request Construction

- <doc:CreateURLRequest>
- ``Foundation``
- ``Method``
- ``URLConstructionError``
- ``URLEncoder``
- ``URLEncoderError``

### Request Bodies

- <doc:ConvertBody>
- <doc:Multipart>
- ``BodyConverter``
- ``DataBodyConverter``
- ``JSONEncoderBodyConverter``
- ``JSONSerializationBodyConverter``
- ``PropertyListEncoderBodyConverter``
- ``StringBodyConverter``
- ``StringBodyConverterError``
- ``URLEncoderBodyConverter``
- ``MultipartBodyConverter``
- ``FormData``
- ``BodyPart``

### Response Validation

- <doc:ValidateResponse>
- ``ResponseValidator``
- ``StatusCodeContentTypeResponseValidator``
- ``StatusCodeContentTypeResponseValidatorError``
- ``ResponseValidationDisposition``
- ``SuccessObjectResponseValidationDisposition``
- ``ErrorObjectResponseValidationDisposition``
- ``ValidationErrorResponseValidationDisposition``

### Response Conversion

- <doc:ConvertResponse>
- ``ResponseConverter``
- ``AsIsResponseConverter``
- ``DataResponseConverter``
- ``EmptyResponseConverter``
- ``JSONDecoderResponseConverter``
- ``JSONSerializationResponseConverter``
- ``JSONSerializationResponseConverterError``
- ``NumberResponseConverter``
- ``NumberResponseConverterError``
- ``PropertyListDecoderResponseConverter``
- ``StringResponseConverter``
- ``StringResponseConverterError``

### Logging

- <doc:LoggingRequestsAndResponses>
