//
//  Header.swift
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

/// An HTTP header that carries credentials for a request.
public struct AuthorizationHeader: Sendable {
   /// The HTTP field name, such as `Authorization`.
   public let name: String

   /// The complete field value, including the authentication scheme when required.
   public let value: String

   // MARK: - Init

   /// Creates a header with a custom name and value.
   ///
   /// - Parameters:
   ///   - name: The HTTP field name.
   ///   - value: The full value to append to the field.
   public init(name: String, value: String) {
      self.name = name
      self.value = value
   }

   // MARK: - Predefined

   /// Creates a bearer token header.
   ///
   /// - Parameters:
   ///   - token: The access token without the `Bearer` prefix.
   /// - Returns: An `Authorization` header with the value `Bearer <token>`.
   public static func bearerAuthorization(_ token: String) -> AuthorizationHeader {
      AuthorizationHeader(name: "Authorization", value: "Bearer \(token)")
   }

   /// Creates an HTTP Basic authentication header.
   ///
   /// - Parameters:
   ///   - base64: The Base64 encoding of `username:password`, without the `Basic` prefix.
   /// - Returns: An `Authorization` header with the value `Basic <base64>`.
   public static func basicAuthorization(_ base64: String) -> AuthorizationHeader {
      AuthorizationHeader(name: "Authorization", value: "Basic \(base64)")
   }
}
