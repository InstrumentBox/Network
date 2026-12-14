//
//  PNGImageBodyConverter.swift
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

#if canImport(UIKit)

import UIKit

/// An error that can occur when encoding an image as PNG.
public enum PNGImageBodyConverterError: Error {
   /// UIKit couldn't encode the supplied image as PNG.
   case cannotConvertToData(UIImage)
}

/// Encodes a `UIImage` as PNG data.
///
/// This converter is available on platforms that support UIKit.
public struct PNGImageBodyConverter: BodyConverter {
   // MARK: - Init

   /// Creates a converter that encodes images as PNG.
   public init() { }

   // MARK: - BodyConverter

   /// The media type `image/png`.
   public var contentType: String {
      "image/png"
   }

   /// Encodes an image as PNG data.
   ///
   /// - Parameters:
   ///   - body: The image to encode.
   /// - Returns: The PNG representation of the image.
   /// - Throws:  `PNGImageBodyConverterError.cannotConvertToData` if encoding fails.
   public func convert(_ body: UIImage) throws -> Data {
      guard let pngData = body.pngData() else {
         throw PNGImageBodyConverterError.cannotConvertToData(body)
      }

      return pngData
   }
}

#endif
