# Evaluate Server Trust

Choose how the client checks a server's TLS certificate for each host.

## Decide Whether to Pin a Certificate or Public Key

By default, ``URLSessionWebClient`` lets `URLSession` handle server trust. Pinning adds
another check. The server's certificate chain must contain a certificate or public key
you've chosen in advance.

- ``PinnedCertsServerTrustPolicy`` requires an exact match between a pinned certificate
  and a certificate in the evaluated chain. A renewed certificate can have the same key
  and still fail this check.
- ``PublicKeysServerTrustPolicy`` requires a public key from the evaluated chain to
  match one of the pinned keys. A certificate renewal can pass this check if the key
  stays the same.

Both policies check the hostname by default. Keep that check enabled. Plan for rotation
by shipping the next certificate or public key before the server switches to it.
An empty set of pins rejects every chain.

## Assign Policies to Hosts

Map each host to a policy in a ``ServerTrustURLAuthenticationHandler``. Use the hostname
alone, without a scheme, port, or path. In this example the two services use separate
sets of pins.

```swift
import Foundation
import Security
import WebCore

func makeClient(certificates: [SecCertificate], keys: [SecKey]) -> URLSessionWebClient {
   let handler = ServerTrustURLAuthenticationHandler(serverTrustPolicies: [
      "api.example.com": PinnedCertsServerTrustPolicy(certs: certificates),
      "images.example.com": PublicKeysServerTrustPolicy(keys: keys)
   ])
   let configuration: URLSessionWebClient.Configuration = .default
   configuration.baseURL = URL(string: "https://api.example.com/")
   configuration.urlAuthenticationHandlers = [handler]
   return URLSessionWebClient(configuration: configuration)
}
```

To load pins from a bundle, use `SecCertificate.all(in:)` or `SecKey.allPublicKeys(in:)`.
The helpers look for DER-encoded certificates with the extensions `.cer`, `.crt`, or
`.der` in lowercase or uppercase. They skip files they can't read or parse. Both pinning
policies use all matching certificates in the main bundle by default. Pass explicit
pins when only some certificates belong to a particular service.

## Understand How the Client Chooses a Policy

The client asks each ``URLAuthenticationHandler`` in order and uses the first one that
accepts the challenge. The server trust handler accepts all server trust challenges,
so put the policies for all your hosts in one handler.

The handler looks for an exact hostname match, then for the fallback key `"*"`. If neither
matches, or the challenge has no trust object, the handler defers to `URLSession`.
If the selected policy rejects the chain, the handler cancels the challenge.

Use ``DefaultServerTrustPolicy`` for an explicit system trust check. To implement a
custom check, conform to ``ServerTrustPolicy``.

## Test with a Private Certificate

For a test server, `allowSelfSigned: true` on ``PinnedCertsServerTrustPolicy`` makes the
supplied certificates the only trust anchors for that evaluation. The policy still
evaluates the chain and checks the pins.

> Warning: ``TrustAllServerTrustPolicy`` accepts every server trust object without checking
> the certificate or hostname. Never use it in production.
