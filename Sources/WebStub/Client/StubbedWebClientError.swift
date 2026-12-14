//
//  StubbedWebClientError.swift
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

/// An error reported by the stub client, a chain, or a response file.
///
/// Catch this protocol to distinguish stub setup and playback errors from errors that
/// a request's validator, converters, or a registered handler might throw.
public protocol WebStubError: LocalizedError { }

/// A failure to find or run a stub for a request.
public enum StubbedWebClientError: WebStubError, Equatable {
   /// No chain matched the named request type and its parameters.
   case cannotFindResponseChain(String)

   /// The selected chain for the named request type has no entries.
   case cannotFindRequestExecution(String)

   /// The latency in seconds is negative, nonfinite, or too large to represent in nanoseconds.
   case invalidLatency(TimeInterval)

   /// A description of the failed lookup or delay.
   public var errorDescription: String? {
      switch self {
         case .cannotFindResponseChain(let type):
            "No stub chain matches the request of type \(type)."
         case .cannotFindRequestExecution(let type):
            "The stub chain for \(type) has no entries."
         case .invalidLatency(let seconds):
            "The simulated delay of \(seconds) seconds is invalid."
      }
   }
}
