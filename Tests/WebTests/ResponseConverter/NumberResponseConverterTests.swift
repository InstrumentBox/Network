//
//  NumberResponseConverterTests.swift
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
import Testing
import Web

@Suite("Binary number responses")
struct NumberResponseConverterTests {
   @Test("Reads native integers without losing precision")
   func integers() throws {
      let signed = try NumberResponseConverter<Int>().convert(response(bytes(of: Int.min)))
      let unsigned = try NumberResponseConverter<UInt64>().convert(response(bytes(of: UInt64.max)))
      #expect(signed == Int.min)
      #expect(unsigned == UInt64.max)
   }

   @Test("Reads a signed integer in either byte order")
   func byteOrder() throws {
      let big = NumberResponseConverter<Int32>(byteOrder: .bigEndian)
      let little = NumberResponseConverter<Int32>(byteOrder: .littleEndian)
      #expect(try big.convert(response(Data([0xFF, 0xFF, 0xFF, 0xFE]))) == -2)
      #expect(try little.convert(response(Data([0xFE, 0xFF, 0xFF, 0xFF]))) == -2)
   }

   @Test("Reads a number from a slice with an unaligned start")
   func slice() throws {
      let body = Data([0xFF, 0x01, 0x23, 0x45, 0x67]).dropFirst()
      let converter = NumberResponseConverter<UInt32>(byteOrder: .bigEndian)
      #expect(try converter.convert(response(body)) == 0x01234567)
   }

   @Test("Decodes IEEE 754 bit patterns in either byte order")
   func floatingPoint() throws {
      let float = NumberResponseConverter<Float>(byteOrder: .bigEndian)
      let double = NumberResponseConverter<Double>(byteOrder: .littleEndian)
      #expect(try float.convert(response(Data([0xBF, 0xC0, 0, 0]))) == -1.5)
      #expect(try double.convert(response(Data([0, 0, 0, 0, 0, 0, 0x04, 0x40]))) == 2.5)
   }

   #if arch(arm64)
   @Test("Reads a half-precision number")
   func halfPrecision() throws {
      let converter = NumberResponseConverter<Float16>(byteOrder: .bigEndian)
      #expect(try converter.convert(response(Data([0x3E, 0]))) == 1.5)
   }
   #endif

   @Test("Uses the platform's width for CGFloat")
   func nativeCGFloat() throws {
      let input = try response(bytes(of: CGFloat(-1.5)))
      #expect(try NumberResponseConverter<CGFloat>().convert(input) == -1.5)
   }

   @Test("Preserves signed zero, infinities and NaN payloads", arguments: [
      UInt32(0x80000000), 0x7F800000, 0x7FC01234
   ])
   func floatingPointBits(bits: UInt32) throws {
      let converter = NumberResponseConverter<Float>(byteOrder: .bigEndian)
      let number = try converter.convert(response(bytes(of: bits.bigEndian)))
      #expect(number.bitPattern == bits)
   }

   @Test("Rejects empty, truncated and oversized bodies", arguments: [0, 1, 3, 5, 8])
   func invalidBodySize(count: Int) throws {
      let input = try response(Data(repeating: 0, count: count))
      #expect(throws: NumberResponseConverterError.invalidBodySize(expected: 4, actual: count)) {
         try NumberResponseConverter<UInt32>().convert(input)
      }
   }

   private func bytes<T: BitwiseCopyable>(of value: T) -> Data {
      Swift::withUnsafeBytes(of: value) { Data($0) }
   }

   private func response(_ data: Data) throws -> Response {
      let url = try #require(URL(string: "https://example.com/count"))
      return Response(request: URLRequest(url: url), statusCode: 200, headers: [:], body: data)
   }
}
