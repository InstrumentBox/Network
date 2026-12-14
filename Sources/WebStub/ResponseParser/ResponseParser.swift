//
//  ResponseParser.swift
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

enum ResponseParser {
   static func parse(_ data: Data, source: URL) throws -> StubResponse {
      var remaining = data
      guard let firstLine = readLine(from: &remaining) else {
         throw ResponseFileError(url: source, line: 1, reason: .statusCodeMissed)
      }
      guard
         let status = String(data: firstLine, encoding: .utf8),
         let statusCode = Int(status)
      else {
         throw ResponseFileError(url: source, line: 1, reason: .incorrectStatusCodeData)
      }

      // Match field names case-insensitively and keep the last spelling and value.
      var headers: [String: (String, String)] = [:]
      var line = 1
      while let bytes = readLine(from: &remaining), !bytes.isEmpty {
         line += 1
         guard let header = String(data: bytes, encoding: .utf8) else {
            throw ResponseFileError(url: source, line: line, reason: .incorrectHeaderData)
         }

         let parts = header.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
         guard parts.count == 2, !parts[0].isEmpty else {
            throw ResponseFileError(url: source, line: line, reason: .incorrectHeader(header))
         }

         headers[parts[0].lowercased()] = (parts[0], parts[1])
      }

      return StubResponse(
         statusCode: statusCode,
         headers: Dictionary(uniqueKeysWithValues: headers.values),
         body: Data(remaining)
      )
   }

   // Only the status and headers use line endings. The body can contain arbitrary bytes.
   private static func readLine(from data: inout Data) -> Data? {
      guard !data.isEmpty else { return nil }
      guard let end = data.firstIndex(of: 0x0A) else {
         let line = data
         data = Data()
         return line
      }

      let line = data[..<end]
      data = data[data.index(after: end)...]
      return line.last == 0x0D ? line.dropLast() : line
   }
}
