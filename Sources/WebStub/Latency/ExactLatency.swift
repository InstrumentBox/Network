//
//  ExactLatency.swift
//
//  Copyright © 2024 Aleksei Zaikin.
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
import Web

/// A fixed delay for every local response or simulated error.
public final class ExactLatency: Latency {
   private let value: TimeInterval

   // MARK: - Init

   /// Creates a fixed delay.
   ///
   /// - Parameters:
   ///   - value: The delay in seconds. Use a finite, nonnegative value.
   public init(value: TimeInterval) {
      self.value = value
   }

   // MARK: - Latency

   /// Returns the same delay for every request.
   ///
   /// - Parameters:
   ///   - request: The request being executed.
   /// - Returns: The configured delay in seconds.
   public func value(for request: some Request) -> TimeInterval { value }
}
