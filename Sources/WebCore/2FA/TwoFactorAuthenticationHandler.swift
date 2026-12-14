//
//  TwoFactorAuthenticationHandler.swift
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

import Web

/// Recognizes responses that require a second factor and handles the challenge.
///
/// Install the handler on ``URLSessionWebClient/Configuration/twoFactorAuthenticationHandler``.
/// See <doc:Handle2FAChallenge> for a one-time code example.
public protocol TwoFactorAuthenticationHandler: AnyObject, Sendable {
   /// Checks whether the server is asking for a second factor.
   ///
   /// - Parameters:
   ///   - response: The HTTP response before validation or conversion.
   /// - Returns: `true` to start a challenge, or `false` to continue with normal validation.
   func responseRequiresTwoFactorAuthentication(_ response: Response) -> Bool

   /// Starts handling a challenge while the client waits for the result.
   ///
   /// You can start a task here to prompt the user and submit a code. On every path,
   /// call `complete(with:)` or `cancel()` on the challenge to resume the client.
   ///
   /// - Parameters:
   ///   - challenge: The challenge for the request that triggered authentication.
   func handle(_ challenge: TwoFactorAuthenticationChallenge)
}
