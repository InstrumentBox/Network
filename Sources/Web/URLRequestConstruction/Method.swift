//
//  Method.swift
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

/// An HTTP method to use when constructing a `URLRequest`.
public struct Method: Equatable, Sendable {
   let raw: String

   // MARK: - Init

   /// Creates a method from its HTTP name.
   ///
   /// - Parameters:
   ///   - raw: The method name exactly as it should appear in the request, such as `"PROPFIND"`.
   public init(_ raw: String) {
      self.raw = raw
   }

   // MARK: - Predefined

   /// The `CONNECT` method.
   public static let connect = Method("CONNECT")

   /// The `DELETE` method.
   public static let delete = Method("DELETE")

   /// The `GET` method.
   public static let get = Method("GET")

   /// The `HEAD` method.
   public static let head = Method("HEAD")

   /// The `OPTIONS` method.
   public static let options = Method("OPTIONS")

   /// The `PATCH` method.
   public static let patch = Method("PATCH")

   /// The `POST` method.
   public static let post = Method("POST")

   /// The `PUT` method.
   public static let put = Method("PUT")

   /// The `TRACE` method.
   public static let trace = Method("TRACE")
}
