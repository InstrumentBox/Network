//
//  URL+Construction.swift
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

/// An error that occurs when resolving a request URL.
public enum URLConstructionError: Error, Equatable {
   /// Foundation couldn't construct a URL from the supplied path and base URL.
   ///
   /// - Parameters:
   ///   - path: The path or absolute URL string.
   ///   - baseURL: The base URL used to resolve a relative path.
   case cannotConstructURL(path: String, baseURL: URL?)
}

extension URL {
   /// Resolves a path against an optional base URL.
   ///
   /// A relative path such as `articles/42` keeps the prefix in `https://api.example.com/v1/`.
   /// A leading slash replaces the base path. An absolute HTTP URL supplies its own host.
   ///
   /// - Parameters:
   ///   - path: A relative path or an absolute URL string.
   ///   - baseURL: The URL to resolve a relative path against, or `nil` to use the path alone.
   /// - Throws: ``URLConstructionError`` if Foundation can't construct the URL.
   public init(path: String, baseURL: URL?) throws {
      let isPathCompleteURL = path.range(of: "://") != nil

      let comps = URLComponents(string: path)
      let completeURL = isPathCompleteURL ? comps?.url : comps?.url(relativeTo: baseURL)

      guard let completeURL else {
         throw URLConstructionError.cannotConstructURL(path: path, baseURL: baseURL)
      }

      self = completeURL
   }

   /// Resolves a path and appends percent-encoded query items.
   ///
   /// Existing query items stay in place. The initializer appends the new items even when a
   /// name already occurs in the path. If all values are `nil` or empty collections, the
   /// original query stays unchanged. For examples, see <doc:CreateURLRequest>.
   ///
   /// - Parameters:
   ///   - path: A relative path or an absolute URL string, optionally including a query.
   ///   - baseURL: The URL to resolve a relative path against, or `nil` to use the path alone.
   ///   - query: The unescaped names and values to add to the query.
   ///   - encoder: The encoder to use for the new query items.
   /// - Throws: ``URLEncoderError`` if a query item can't be encoded, or ``URLConstructionError``
   ///           if Foundation can't construct the URL.
   public init(
      path: String,
      baseURL: URL?,
      query: [String: (any Sendable)?],
      encoder: URLEncoder = URLEncoder()
   ) throws {
      let isPathCompleteURL = path.range(of: "://") != nil

      var comps = URLComponents(string: path)
      let encodedQuery = try encoder.encode(query)
      if !encodedQuery.isEmpty {
         var existingQuery = comps?.percentEncodedQuery ?? ""
         if !existingQuery.isEmpty, !existingQuery.hasSuffix("&") {
            existingQuery += "&"
         }
         comps?.percentEncodedQuery = existingQuery + encodedQuery
      }
      let completeURL = isPathCompleteURL ? comps?.url : comps?.url(relativeTo: baseURL)

      guard let completeURL else {
         throw URLConstructionError.cannotConstructURL(path: path, baseURL: baseURL)
      }

      self = completeURL
   }
}
