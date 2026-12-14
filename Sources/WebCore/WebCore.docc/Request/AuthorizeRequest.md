# Authorize Requests

Add an HTTP header to requests that need credentials, and skip it for public endpoints.

## Supply a Bearer Token

Implement ``RequestAuthorizer`` to supply a header just before the client sends a request.
The client awaits `authorizationHeader(for:)`, so you can read the token from the keychain
or refresh it if it has expired. If the method throws, the client propagates the error
without sending the request.

```swift
import Foundation
import Web
import WebCore

struct BearerAuthorizer: RequestAuthorizer {
   let token: String

   func authorizationHeader(for request: some Request) async throws -> AuthorizationHeader {
      .bearerAuthorization(token)
   }
}

func makeClient(token: String) -> URLSessionWebClient {
   let configuration: URLSessionWebClient.Configuration = .default
   configuration.baseURL = URL(string: "https://api.example.com/")
   configuration.requestAuthorizer = BearerAuthorizer(token: token)
   return URLSessionWebClient(configuration: configuration)
}
```

Pass the token alone. ``AuthorizationHeader/bearerAuthorization(_:)`` adds the `Bearer` prefix.
For HTTP Basic authentication, pass the Base64-encoded `username:password` string to
``AuthorizationHeader/basicAuthorization(_:)``.

The client appends the header value to the request. If the authorizer supplies
`Authorization`, leave that field out of the request's own headers.

## Skip Authorization for Public Endpoints

By default, the authorizer adds its header to every request except those that conform to
`NonAuthorizableRequest`. Use `@SkippedAuthorization` to add that conformance.

```swift
struct APIError: Error, Decodable {
   let message: String
}

@SkippedAuthorization
@GET<String, APIError>("status")
struct ServiceStatusRequest { }
```

You can also conform to `NonAuthorizableRequest` directly. If you override
`needsAuthorization(for:)`, check for that conformance to keep the same behavior.
Skipping authorization leaves any headers you added to the request in place.

The default implementation of `needsAuthorization(for:)` doesn't check the destination
host. Use a separate client for services that shouldn't receive the token.
