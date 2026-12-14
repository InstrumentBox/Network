//
//  PublicKeysServerTrustPolicy.swift
//
//  Copyright © 2022 Aleksei Zaikin.
//
//  Permission is hereby granted, free of charge, to any person obtaining a copy
//  of this software and associated documentation files (the "Software"), to deal
//  in the Software without restriction, including without limitation the rights
//  to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
//  copies of the Software, and to permit persons to whom the Software is
//  furnished to do so, subject to the following conditions:
//
//  The above copyright notice and this permission notice shall be included in
//  all copies or substantial portions of the Software.
//
//  THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
//  IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
//  FITNESS FOR A PARTICULAR PURPOSE AND NON-INFRINGEMENT. IN NO EVENT SHALL THE
//  AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
//  LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
//  OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
//  THE SOFTWARE.
//

@preconcurrency
import Foundation

/// A policy that requires a trusted certificate chain containing a pinned public key.
///
/// A renewed certificate can still match a pin if it uses the same key. Include the
/// replacement public key in your pins before rotating keys on the server.
public final class PublicKeysServerTrustPolicy: ServerTrustPolicy {
   private let keys: [SecKey]
   private let evaluateHost: Bool

   // MARK: - Init

   /// Creates a public key pinning policy.
   ///
   /// - Parameters:
   ///   - keys: The public keys to pin. Defaults to the keys that
   ///           `SecKey.allPublicKeys(in:)` loads from certificates in the main bundle.
   ///   - evaluateHost: Whether to verify the hostname. Defaults to `true`.
   public init(keys: [SecKey] = SecKey.allPublicKeys(), evaluateHost: Bool = true) {
      self.keys = keys
      self.evaluateHost = evaluateHost
   }

   // MARK: - ServerTrustPolicy

   /// Checks the certificate chain and compares its public keys with the pins.
   ///
   /// - Parameters:
   ///   - serverTrust: The trust object from the authentication challenge.
   ///   - host: The hostname to verify when hostname checks are enabled.
   /// - Returns: `true` if the chain passes trust evaluation and contains a pinned public key.
   public func evaluate(_ serverTrust: SecTrust, for host: String) -> Bool {
      let host = host as CFString
      let policy = SecPolicyCreateSSL(true, evaluateHost ? host : nil)
      SecTrustSetPolicies(serverTrust, policy)
      guard SecTrustEvaluateWithError(serverTrust, nil) else {
         return false
      }

      let serverKeys = serverTrust.certificates.compactMap(\.publicKey)
      for serverKey in serverKeys {
         for key in keys {
            if serverKey.equals(to: key) {
               return true
            }
         }
      }
      return false
   }
}
