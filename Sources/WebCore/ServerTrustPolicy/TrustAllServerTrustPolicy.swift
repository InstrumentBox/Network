//
//  TrustAllServerTrustPolicy.swift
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

/// A policy that accepts every server trust object without checking the certificate or host.
///
/// - Warning: Never use this policy in production. For development, configure the test
///            device to trust your test certificate or use ``PinnedCertsServerTrustPolicy``.
public final class TrustAllServerTrustPolicy: ServerTrustPolicy {
   // MARK: - Init

   /// Creates a policy that skips server trust checks.
   public init() { }

   // MARK: - ServerTrustPolicy

   /// Accepts the server without evaluating the trust object.
   ///
   /// - Parameters:
   ///   - serverTrust: The trust object, which this policy ignores.
   ///   - host: The hostname, which this policy ignores.
   /// - Returns: Always `true`.
   public func evaluate(_ serverTrust: SecTrust, for host: String) -> Bool { true }
}
