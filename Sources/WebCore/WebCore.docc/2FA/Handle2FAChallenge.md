# Handle Two-Factor Authentication

Ask the user for a one-time code and resend the request with the code in an HTTP header.

## Recognize a Challenge

Use ``TwoFactorAuthenticationHandler`` when your API expects the client to repeat the same
request to verify a code. The client calls `responseRequiresTwoFactorAuthentication(_:)`
before it validates the response. If you return `true`, the client calls `handle(_:)` and
waits for you to finish the challenge.

In this example the API signals a challenge with HTTP 401 and the header
`X-Code-Required: 1`. The JSON body contains a masked destination such as
`{"destination":"***-1234"}`. A 401 without that header goes through normal validation.

```swift
import Foundation
import Web
import WebCore

private struct ChallengeDetails: Decodable, Sendable {
   let destination: String
}

final class CodeHandler: TwoFactorAuthenticationHandler {
   typealias Prompt = @MainActor @Sendable (String) async -> String?

   private let prompt: Prompt

   init(prompt: @escaping Prompt) {
      self.prompt = prompt
   }

   func responseRequiresTwoFactorAuthentication(_ response: Response) -> Bool {
      response.statusCode == 401 && response.headers.contains {
         $0.key.lowercased() == "x-code-required" && $0.value == "1"
      }
   }

   func handle(_ challenge: TwoFactorAuthenticationChallenge) {
      Task {
         do {
            let details = try await challenge.convertedResponse(
               using: JSONDecoderResponseConverter<ChallengeDetails>()
            )
            guard let code = await prompt(details.destination) else {
               await challenge.cancel()
               return
            }

            try await challenge.authenticate(headerName: "X-Code", headerValue: code)
            await challenge.complete()
         } catch {
            await challenge.complete(with: error)
         }
      }
   }
}
```

## Connect the Handler to Your UI

Pass a closure that displays the destination and asks for the code on the main actor.
Return `nil` if the user dismisses the prompt.

```swift
func makeClient(prompt: @escaping CodeHandler.Prompt) -> URLSessionWebClient {
   let configuration: URLSessionWebClient.Configuration = .default
   configuration.baseURL = URL(string: "https://api.example.com/")
   configuration.twoFactorAuthenticationHandler = CodeHandler(prompt: prompt)
   return URLSessionWebClient(configuration: configuration)
}
```

## Finish Every Challenge

The call to `execute(_:)` stays suspended until you finish the challenge. Call one of the
following methods on every path through your handler.

- `complete()` passes the latest response to the request's validator. The client then
  converts the response or throws the resulting error.
- `complete(with:)` passes your error to the caller.
- `cancel()` makes `execute(_:)` throw ``TwoFactorAuthenticationChallengeError/cancelled``.

A successful call to `authenticate(headerName:headerValue:)` means the server responded.
The server can still reject the code. To let the user try again, inspect
`await challenge.responseStatusCode` before calling `complete()`. The client calls the
handler only for the initial response.

If the API issues a new code when you repeat a request, use `try await challenge.refresh()`.
Both `refresh()` and `authenticate(headerName:headerValue:)` reuse the request from the
latest response. Each authentication attempt appends a header value, so an earlier code
can carry over to the next attempt. Check that your API accepts this behavior before
offering retries.
