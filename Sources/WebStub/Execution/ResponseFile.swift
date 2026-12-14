//
//  ResponseFile.swift
//
//  Copyright © 2026 Aleksei Zaikin.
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

/// An error reading a registered response file.
public enum FilenameRequestExecutionError: WebStubError, Equatable {
   /// The client couldn't read the local file at the given URL.
   case cannotCreateResponseParser(URL)

   /// The path of the file that couldn't be read.
   public var errorDescription: String? {
      switch self {
         case .cannotCreateResponseParser(let url):
            "Unable to read the stub response at \(url.absoluteString)."
      }
   }
}

actor ResponseFile {
   private let url: URL
   private var cached: StubResponse?

   // MARK: - Init

   init(url: URL) {
      self.url = url
   }

   // MARK: - Loading

   func load() throws -> StubResponse {
      if let cached { return cached }

      guard url.isFileURL, let data = try? Data(contentsOf: url) else {
         throw FilenameRequestExecutionError.cannotCreateResponseParser(url)
      }

      let response = try ResponseParser.parse(data, source: url)
      cached = response
      return response
   }
}
