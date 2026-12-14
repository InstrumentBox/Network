//
//  DefaultServerTrustPolicy.swift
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

/// A policy that uses the system's TLS trust evaluation.
///
/// Keep hostname verification enabled to check that the server's certificate covers
/// the host you contacted.
public final class DefaultServerTrustPolicy: ServerTrustPolicy {
   private let evaluateHost: Bool

   // MARK: - Init

   /// Creates a policy that checks the server's certificate chain.
   ///
   /// - Parameters:
   ///   - evaluateHost: Whether to verify the hostname. Defaults to `true`.
   public init(evaluateHost: Bool = true) {
      self.evaluateHost = evaluateHost
   }

   // MARK: - ServerTrustPolicy

   /// Applies the system's SSL server policy to the trust object.
   ///
   /// - Parameters:
   ///   - serverTrust: The trust object from the authentication challenge.
   ///   - host: The hostname to verify when hostname checks are enabled.
   /// - Returns: `true` if the system accepts the certificate chain under this policy.
   public func evaluate(_ serverTrust: SecTrust, for host: String) -> Bool {
      let host = host as CFString
      let policy = SecPolicyCreateSSL(true, evaluateHost ? host : nil)
      SecTrustSetPolicies(serverTrust, policy)
      return SecTrustEvaluateWithError(serverTrust, nil)
   }
}
