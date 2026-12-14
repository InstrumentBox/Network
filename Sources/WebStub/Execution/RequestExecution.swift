//
//  RequestExecution.swift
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
import Logging
import Web

enum RequestExecution: Sendable {
   case fallback(any WebClient)
   case stub(@Sendable (any Request, URLRequest) async throws -> StubResponse)

   func execute<Success: Sendable>(
      _ request: some Request<Success>,
      configuration: StubbedWebClient.Configuration
   ) async throws -> Success {
      switch self {
         case let .fallback(client):
            return try await client.execute(request)
         case let .stub(handler):
            let urlRequest = try request.toURLRequest(with: nil)
            webStubTraceRequest(request, convertedTo: urlRequest)
            webStubTraceRequestCURL(request, convertedTo: urlRequest)

            if let latency = configuration.latency {
               let seconds = latency.value(for: request)
               let nanoseconds = seconds * 1_000_000_000
               guard nanoseconds >= 0, nanoseconds < Double(UInt64.max) else {
                  throw StubbedWebClientError.invalidLatency(seconds)
               }

               try await configuration.sleep(UInt64(nanoseconds))
            }

            try Task.checkCancellation()
            let stub = try await handler(request, urlRequest)
            try Task.checkCancellation()
            let response = Response(
               request: urlRequest,
               statusCode: stub.statusCode,
               headers: stub.headers,
               body: stub.body
            )
            webStubTraceResponse(response, for: request)
            let disposition = request.responseValidator.validate(response)
            return try disposition.processResponse(response, for: request)
      }
   }
}
