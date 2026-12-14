//
//  PinnedCertsServerTrustPolicy.swift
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

import Foundation

/// A policy that requires a trusted certificate chain containing a pinned certificate.
///
/// The policy compares the encoded certificates byte for byte. A renewed certificate
/// can fail the comparison even when its public key stays the same. Include the replacement
/// certificate in your pins before the server switches to it.
public final class PinnedCertsServerTrustPolicy: ServerTrustPolicy {
   private let certs: [SecCertificate]
   private let evaluateHost: Bool
   private let allowSelfSigned: Bool

   // MARK: - Init

   /// Creates a certificate pinning policy.
   ///
   /// - Parameters:
   ///   - certs: The certificates to pin. Defaults to the certificates that
   ///            `SecCertificate.all(in:)` loads from the main bundle.
   ///   - evaluateHost: Whether to verify the hostname. Defaults to `true`.
   ///   - allowSelfSigned: Whether to use the pinned certificates as the only trust anchors.
   ///                      Defaults to `false`. Use this option only for testing.
   public init(
      certs: [SecCertificate] = SecCertificate.all(),
      evaluateHost: Bool = true,
      allowSelfSigned: Bool = false
   ) {
      self.certs = certs
      self.evaluateHost = evaluateHost
      self.allowSelfSigned = allowSelfSigned
   }

   // MARK: - ServerTrustPolicy

   /// Checks the certificate chain and compares each certificate with the pins.
   ///
   /// - Parameters:
   ///   - serverTrust: The trust object from the authentication challenge.
   ///   - host: The hostname to verify when hostname checks are enabled.
   /// - Returns: `true` if the chain passes trust evaluation and contains a pinned certificate.
   public func evaluate(_ serverTrust: SecTrust, for host: String) -> Bool {
      let host = host as CFString
      let policy = SecPolicyCreateSSL(true, evaluateHost ? host : nil)
      SecTrustSetPolicies(serverTrust, policy)

      if allowSelfSigned {
         SecTrustSetAnchorCertificates(serverTrust, certs as CFArray)
         SecTrustSetAnchorCertificatesOnly(serverTrust, true)
      }

      guard SecTrustEvaluateWithError(serverTrust, nil) else {
         return false
      }

      let serverCerts = serverTrust.certificates
      for serverCert in serverCerts {
         for cert in certs {
            if serverCert.equals(to: cert) {
               return true
            }
         }
      }
      return false
   }
}
