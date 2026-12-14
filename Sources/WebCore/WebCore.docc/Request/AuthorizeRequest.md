# Authorize Requests

Use a request authorizer to add an authorization header to outgoing requests.

## Implement a Request Authorizer

Conform to ``RequestAuthorizer`` and return an ``AuthorizationHeader`` from
`authorizationHeader(for:)`. This method is asynchronous, so you can fetch a token
from the keychain or refresh an expired token before returning the header.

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
```

Set the authorizer on the configuration before creating the client.

```swift
func makeClient(token: String) -> URLSessionWebClient {
   let configuration: URLSessionWebClient.Configuration = .default
   configuration.baseURL = URL(string: "https://api.example.com/")
   configuration.requestAuthorizer = BearerAuthorizer(token: token)
   return URLSessionWebClient(configuration: configuration)
}
```

## Skip Authorization for Individual Requests

For a public endpoint, combine `@SkippedAuthorization` with the HTTP method macro.
Here `@GET` generates the request and `@SkippedAuthorization` adds conformance to
`NonAuthorizableRequest`.

```swift
struct APIError: Error, Decodable {
   let message: String
}

@SkippedAuthorization
@GET<String, APIError>("status")
struct ServiceStatusRequest { }
```

If you implement `Request` yourself, you can also declare conformance to
`NonAuthorizableRequest` directly. The default implementation of `needsAuthorization(for:)`
returns `false` for these requests, so the client skips the authorizer's header.
If you override this method, check for `NonAuthorizableRequest` to retain that behavior.
