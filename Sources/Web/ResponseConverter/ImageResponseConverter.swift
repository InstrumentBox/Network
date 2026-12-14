//
//  ImageResponseConverter.swift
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

/// An error that can occur when decoding an image.
public enum ImageResponseConverterError: Error {
   /// UIKit couldn't create an image from the response body.
   case cannotConvertToImage
}

/// Decodes the response body as a `UIImage`.
///
/// This converter is available on platforms that support UIKit.
public struct ImageResponseConverter: ResponseConverter {
   private let scale: CGFloat

   // MARK: - Init

   /// Creates an image converter with the specified scale.
   ///
   /// - Parameters:
   ///   - scale: The number of pixels per point. For example, a 200-pixel image is 100 points
   ///            wide at a scale of `2.0`. The default is `1.0`.
   public init(scale: CGFloat = 1.0) {
      self.scale = scale
   }
   
   // MARK: - ResponseConverter

   /// Decodes the response body at the selected scale.
   ///
   /// - Parameters:
   ///   - response: The HTTP response containing the image data.
   /// - Returns: The decoded image.
   /// - Throws:  `ImageResponseConverterError.cannotConvertToImage` if decoding fails.
   public func convert(_ response: Response) throws -> UIImage {
      guard let image = UIImage(data: response.body, scale: scale) else {
         throw ImageResponseConverterError.cannotConvertToImage
      }

      return image
   }
}

#endif
