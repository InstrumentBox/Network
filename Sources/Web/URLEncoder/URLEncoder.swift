//
//  URLEncoder.swift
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

/// An error that occurs when encoding a URL component.
public enum URLEncoderError: Error {
   /// The supplied string couldn't be percent-encoded or the path segment was empty.
   case cannotPercentEncode(String)
}

/// An encoder for URL queries and form data.
///
/// Use ``encode(_:)`` for a dictionary of parameters and ``encodePathSegment(_:)`` for an
/// individual path value. See <doc:CreateURLRequest> for examples.
public final class URLEncoder: Sendable {
   /// The default array key format for new encoders.
   ///
   /// The initial setting is ``BracketsArrayKeyEncoding``. Set this value at startup before
   /// creating encoders concurrently.
   nonisolated(unsafe)
   public static var arrayKeyEncoding: any ArrayKeyEncoding = BracketsArrayKeyEncoding()

   /// The default Boolean format for new encoders.
   ///
   /// The initial setting is ``LiteralBoolEncoding``. Set this value at startup before
   /// creating encoders concurrently.
   nonisolated(unsafe)
   public static var boolEncoding: any BoolEncoding = LiteralBoolEncoding()

   /// The characters the encoder leaves unescaped in query names and values.
   public static let allowedCharacterSet: CharacterSet = {
      let delimiters = ":#[]@"
      let subDelimiters = "!$&'()*+,;="
      let encodableCharacterSet = CharacterSet(charactersIn: delimiters + subDelimiters)
      return CharacterSet.urlQueryAllowed.subtracting(encodableCharacterSet)
   }()

   private let arrayKeyEncoding: any ArrayKeyEncoding
   private let boolEncoding: any BoolEncoding

   // MARK: - Init

   /// Creates an encoder with the specified array and Boolean formats.
   ///
   /// - Parameters:
   ///   - arrayKeyEncoding: How to format the key for each array element. Defaults to
   ///                       `URLEncoder.arrayKeyEncoding`.
   ///   - boolEncoding: How to represent Boolean values. Defaults to `URLEncoder.boolEncoding`.
   public init(
      arrayKeyEncoding: any ArrayKeyEncoding = URLEncoder.arrayKeyEncoding,
      boolEncoding: any BoolEncoding = URLEncoder.boolEncoding
   ) {
      self.arrayKeyEncoding = arrayKeyEncoding
      self.boolEncoding = boolEncoding
   }

   // MARK: - Encoding

   /// Encodes a value as one URL path segment.
   ///
   /// For example, `"a/b"` becomes `"a%2Fb"`. The encoder also escapes `.` and `..` when either
   /// one makes up the whole segment.
   ///
   /// - Parameters:
   ///   - value: The original value before percent encoding.
   /// - Returns: A single percent-encoded path segment.
   /// - Throws:  ``URLEncoderError`` if the value is empty or encoding fails.
   public static func encodePathSegment(_ value: String) throws -> String {
      var allowed = CharacterSet.urlPathAllowed
      allowed.remove(charactersIn: "/%?#:")
      if value == "." || value == ".." {
         allowed.remove(charactersIn: ".")
      }
      guard
         !value.isEmpty,
         let segment = value.addingPercentEncoding(withAllowedCharacters: allowed)
      else {
         throw URLEncoderError.cannotPercentEncode(value)
      }

      return segment
   }

   /// Encodes a dictionary as a query string without a leading question mark.
   ///
   /// The encoder sorts top-level keys, repeats the key for each array element, and uses
   /// brackets for nested dictionary keys. For example, `["user": ["id": 7]]` produces
   /// `user%5Bid%5D=7`. It skips `nil` values at any depth and keeps empty strings as `key=`.
   ///
   /// - Parameters:
   ///   - dict: The unescaped parameter names and values.
   /// - Returns: Percent-encoded name and value pairs joined by `&`.
   /// - Throws:  ``URLEncoderError`` if a name or value can't be percent-encoded.
   public func encode(_ dict: [String: (any Sendable)?]) throws -> String {
      var encoded: [String] = []
      for (key, value) in dict.sorted(by: { $0.key < $1.key }) {
         try encode(key: key, value: value, into: &encoded)
      }
      return encoded.joined(separator: "&")
   }

   private func encode(key: String, value: Any?, into components: inout [String]) throws {
      guard let value else { return }
      switch value {
         case let optional as any OptionalParameter:
            try encode(key: key, value: optional.wrappedValue, into: &components)
         case let parameters as [String: Any]:
            for (nestedKey, value) in parameters {
               try encode(key: "\(key)[\(nestedKey)]", value: value, into: &components)
            }
         case let values as [Any]:
            for value in values {
               try encode(key: arrayKeyEncoding.encode(key), value: value, into: &components)
            }
         case let value as NSNumber where CFGetTypeID(value) == CFBooleanGetTypeID():
            let encoded = "\(try encode(key))=\(boolEncoding.encode(value.boolValue))"
            components.append(encoded)
         case let value as Bool:
            let encoded = "\(try encode(key))=\(boolEncoding.encode(value))"
            components.append(encoded)
         default:
            let encoded = "\(try encode(key))=\(try encode("\(value)"))"
            components.append(encoded)
      }
   }

   private func encode(_ string: String) throws -> String {
      guard let encoded = string.addingPercentEncoding(
         withAllowedCharacters: URLEncoder.allowedCharacterSet
      ) else {
         throw URLEncoderError.cannotPercentEncode(string)
      }

      return encoded
   }
}

// An optional stored in a heterogeneous collection can still be boxed inside Any.
private protocol OptionalParameter {
   var wrappedValue: Any? { get }
}

extension Optional: OptionalParameter {
   fileprivate var wrappedValue: Any? { self }
}
