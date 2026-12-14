//
//  JPEGImageBodyConverter.swift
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

/// An error that can occur when encoding an image as JPEG.
public enum JPEGImageBodyConverterError: Error {
   /// UIKit couldn't encode the supplied image as JPEG.
   case cannotConvertToData(UIImage)
}

/// Encodes a `UIImage` as JPEG data.
///
/// This converter is available on platforms that support UIKit.
public struct JPEGImageBodyConverter: BodyConverter {
   private let compressionQuality: CGFloat

   // MARK: - Init

   /// Creates a JPEG converter with the specified image quality.
   ///
   /// - Parameters:
   ///   - compressionQuality: A value from `0.0` for maximum compression to `1.0` for the
   ///                         highest quality. The default is `1.0`.
   public init(compressionQuality: CGFloat = 1.0) {
      self.compressionQuality = compressionQuality
   }

   // MARK: - BodyConverter

   /// The media type `image/jpeg`.
   public var contentType: String {
      "image/jpeg"
   }

   /// Encodes an image as JPEG data.
   ///
   /// - Parameters:
   ///   - body: The image to encode.
   /// - Returns: The JPEG representation of the image.
   /// - Throws:  `JPEGImageBodyConverterError.cannotConvertToData` if encoding fails.
   public func convert(_ body: UIImage) throws -> Data {
      guard let jpegData = body.jpegData(compressionQuality: compressionQuality) else {
         throw JPEGImageBodyConverterError.cannotConvertToData(body)
      }

      return jpegData
   }
}

#endif
