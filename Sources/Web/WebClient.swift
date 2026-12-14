//
//  WebClient.swift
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

/// A client that executes requests and returns their typed results.
///
/// Pass a client to the code that uses it so you can switch between a live service and test
/// fixtures. The package provides `URLSessionWebClient` in `WebCore` and `StubbedWebClient`
/// in `WebStub`. Neither client supports background URL sessions.
public protocol WebClient: Sendable {
   /// Executes a request and processes the response.
   ///
   /// - Parameters:
   ///   - request: The request to execute.
   /// - Returns: The value produced by the request's success converter.
   /// - Throws:  The API error from the error converter, or an error encountered while building
   ///            the request, obtaining the response, validating it, or converting it.
   func execute<SuccessObject: Sendable>(
      _ request: some Request<SuccessObject>
   ) async throws -> SuccessObject
}
