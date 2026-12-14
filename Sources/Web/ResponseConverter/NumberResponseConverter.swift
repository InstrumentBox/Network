//
//  NumberResponseConverter.swift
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

/// An error reading a binary number from an HTTP response.
public enum NumberResponseConverterError: Error, Equatable {
   /// The body doesn't contain exactly one value of the requested type.
   ///
   /// - Parameters:
   ///   - expected: The size of the requested type in bytes.
   ///   - actual: The number of bytes in the response body.
   case invalidBodySize(expected: Int, actual: Int)
}

/// Reads a single integer or floating-point value directly from the response bytes.
///
/// The body must contain exactly `MemoryLayout<ConvertedResponse>.size` bytes. Use a type
/// such as `Int32` or `UInt64` when the server specifies the width of the value.
public struct NumberResponseConverter<
   ConvertedResponse: Numeric & BitwiseCopyable & Sendable
>: ResponseConverter {
   /// The order of the bytes in the response body.
   public enum ByteOrder: Sendable {
      /// Use the platform's native byte order.
      case native

      /// The least significant byte comes first.
      case littleEndian

      /// The most significant byte comes first.
      case bigEndian

      fileprivate var needsSwap: Bool {
#if _endian(little)
         self == .bigEndian
#else
         self == .littleEndian
#endif
      }
   }

   private let byteOrder: ByteOrder

   // MARK: - Init

   /// Creates a converter for a binary integer.
   ///
   /// - Parameters:
   ///   - byteOrder: The byte order used by the server. Defaults to the platform's native order.
   public init(byteOrder: ByteOrder = .native) where ConvertedResponse: FixedWidthInteger {
      self.byteOrder = byteOrder
   }

   /// Creates a converter for a binary floating-point value.
   ///
   /// - Parameters:
   ///   - byteOrder: The byte order used by the server. Defaults to the platform's native order.
   public init(byteOrder: ByteOrder = .native) where ConvertedResponse: BinaryFloatingPoint {
      self.byteOrder = byteOrder
   }

   // MARK: - ResponseConverter

   /// Reads the entire body as one binary number, preserving its bit pattern.
   ///
   /// - Parameters:
   ///   - response: The HTTP response containing the binary value.
   /// - Returns: The number represented by the response bytes.
   /// - Throws:  `NumberResponseConverterError.invalidBodySize(expected:actual:)` if the body
   ///            has too few or too many bytes for the requested type.
   public func convert(_ response: Response) throws -> ConvertedResponse {
      let size = MemoryLayout<ConvertedResponse>.size
      guard response.body.count == size else {
         throw NumberResponseConverterError.invalidBodySize(
            expected: size,
            actual: response.body.count
         )
      }

      var number = response.body.withUnsafeBytes {
         $0.loadUnaligned(as: ConvertedResponse.self)
      }
      if byteOrder.needsSwap {
         Swift::withUnsafeMutableBytes(of: &number) { buffer in
            var bytes = buffer
            bytes.reverse()
         }
      }
      return number
   }
}
