//
//  ResponseParserError.swift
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

/// A problem with the status code or headers in a response file.
///
/// Inspect ``ResponseFileError/reason`` to find out why parsing failed.
public enum ResponseParserError: WebStubError, Equatable {
   /// The first line couldn't be read as a UTF-8 string containing an integer.
   case incorrectStatusCodeData

   /// The file ended before the parser received a status code.
   case statusCodeMissed

   /// A header line contains invalid UTF-8.
   case incorrectHeaderData

   /// The supplied header line is missing a field name or a colon.
   case incorrectHeader(String)

   /// A description of the invalid status line or header.
   public var errorDescription: String? {
      switch self {
         case .statusCodeMissed:
            "The response file is empty. Add an HTTP status code on the first line."
         case .incorrectStatusCodeData:
            "Expected a numeric HTTP status code on the first line."
         case .incorrectHeaderData:
            "The header contains invalid UTF-8."
         case .incorrectHeader:
            "Expected a header name followed by a colon."
      }
   }
}

/// A parsing error with the location of the invalid line in a response file.
///
/// See <doc:GettingStarted> for the file format.
public struct ResponseFileError: WebStubError, Equatable {
   /// The URL of the response file.
   public let url: URL

   /// The line number, starting at one.
   public let line: Int

   /// The problem the parser found on this line.
   public let reason: ResponseParserError

   /// A description of the problem that includes the file path and line number.
   public var errorDescription: String? {
      "\(reason.localizedDescription) Check line \(line) of \(url.path)."
   }
}
