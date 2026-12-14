# Validate a Response

Decide which responses count as successes, which contain API errors and which to reject
before decoding.

## How the Default Validator Works

Every ``Request`` uses ``StatusCodeContentTypeResponseValidator`` unless you supply a different
`responseValidator`. By default, status codes from 200 through 299 count as successes.

When the request includes an `Accept` header and the response includes a `Content-Type`
header, the validator also checks the media type. A mismatch takes precedence over the
status code, even for an error response.

For example, suppose the request specifies `Accept: application/json`.

| Status | Response `Content-Type`           | Result                                       |
|--------|-----------------------------------|----------------------------------------------|
| 200    | `application/json; charset=utf-8` | Return the value from the success converter. |
| 404    | `application/json`                | Throw the error from the error converter.    |
| 200    | `text/html`                       | Throw a validation error before decoding.    |
| 503    | Missing                           | Use the error converter based on status.     |

The validator ignores parameters such as `charset` in the response's `Content-Type`. It
accepts a comma-separated list of media types and wildcards such as `image/*` in `Accept`.
If the validator can't parse the response media type or finds no valid types in `Accept`,
it uses the status code alone.

When the media types don't match, the client throws
`StatusCodeContentTypeResponseValidatorError.unacceptableContentType`. The error includes
both the requested types and the type the server sent.

## Choose Which Status Codes Count as Success

If a service returns a completed report with status 200 and a pending report with status
202, you may want to handle only 200 as a success. Pass the accepted codes to the default
validator to keep its media type checks.

```swift
import Foundation
import Web

struct Report: Decodable, Sendable {
   let total: Int
}

struct ReportError: Error, Decodable {
   let message: String
}

@GET<Report, ReportError>("reports/:id")
@Headers(["Accept": "application/json"])
struct GetReport {
   @Path let id: Int

   var responseValidator: any ResponseValidator {
      StatusCodeContentTypeResponseValidator(acceptableStatusCodes: [200])
   }
}
```

With this configuration, the server must send a body that decodes as `ReportError` for
status 202. If it sends an empty body, the JSON decoder throws a decoding error.

## Handle a Special Status Without Decoding

Implement ``ResponseValidator`` if a status code has a meaning specific to your API.
The validator returns a ``ResponseValidationDisposition`` that tells the client how to
process the response. Here, a pending report produces a local error even if the server
sends no body.

```swift
enum ReportStateError: Error {
   case pending
}

struct ReportValidator: ResponseValidator {
   func validate(_ response: Response) -> any ResponseValidationDisposition {
      if response.statusCode == 202 {
         return ValidationErrorResponseValidationDisposition(error: ReportStateError.pending)
      }
      return StatusCodeContentTypeResponseValidator().validate(response)
   }
}
```

To use this rule, return `ReportValidator()` from `GetReport.responseValidator`. For every
other status, the example delegates to the default validator.

You can also return ``SuccessObjectResponseValidationDisposition`` to use the request's success
converter or ``ErrorObjectResponseValidationDisposition`` to use its error converter. See
<doc:ConvertResponse> for examples of both kinds of converter.
