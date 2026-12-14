//
//  RandomLatency.swift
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

/// A delay chosen at random each time the client runs a local stub.
public final class RandomLatency: Latency {
   private let range: ClosedRange<TimeInterval>

   // MARK: - Init

   /// Creates a policy that samples delays from a closed range.
   ///
   /// - Parameters:
   ///   - range: The range of delays in seconds. Use finite, nonnegative bounds.
   public init(range: ClosedRange<TimeInterval>) {
      self.range = range
   }

   // MARK: - Latency

   /// Chooses a new delay for the request.
   ///
   /// - Parameters:
   ///   - request: The request being executed.
   /// - Returns: A random number of seconds in the configured range.
   public func value(for request: some Request) -> TimeInterval {
      // Let the client report an invalid range before asking Swift to sample it.
      guard range.lowerBound >= 0 else { return range.lowerBound }
      guard range.upperBound * 1_000_000_000 < Double(UInt64.max) else {
         return range.upperBound
      }
      return .random(in: range)
   }
}
