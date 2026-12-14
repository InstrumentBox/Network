//
//  BracketsURLEncoderArrayKeyEncoding.swift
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

extension URLEncoder {
   /// Appends `[]` to the key for each array element, as in `tag[]=swift`.
   public struct BracketsArrayKeyEncoding: ArrayKeyEncoding {
      // MARK: - Init

      /// Creates a strategy that appends brackets to array keys.
      public init() { }

      // MARK: - URLEncoderArrayKeyEncoding

      /// Formats the key for one array element.
      ///
      /// - Parameters:
      ///   - key: The array's parameter name.
      /// - Returns: The key followed by `[]`.
      public func encode(_ key: String) -> String {
         return key + "[]"
      }
   }
}
