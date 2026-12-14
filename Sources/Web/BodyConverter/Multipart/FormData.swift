//
//  FormData.swift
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

/// A named form field or file in a multipart request.
///
/// The part includes a `Content-Disposition` header with the field name and optional filename.
/// Its converter supplies the `Content-Type` header and encodes the field's value.
public struct FormData<Body: Sendable>: BodyPart {
   /// The field name in the part's `Content-Disposition` header.
   public let name: String

   /// The filename to send with the part, or `nil` to omit it.
   public let fileName: String?

   /// Additional headers for this part.
   public let headers: [String: String]?

   /// The field value before encoding.
   public let body: Body

   /// The converter that encodes the field value and supplies its media type.
   public let converter: any BodyConverter<Body>

   // MARK: - Init

   /// Creates a form field and stores its value for later encoding.
   ///
   /// The part writes names and header values without escaping them.
   /// Use field names and filenames that are safe to include in a quoted header value.
   ///
   /// - Parameters:
   ///   - name: The field name the server expects.
   ///   - fileName: The filename for a file upload. Defaults to `nil`.
   ///   - headers: Extra headers to include after `Content-Disposition` and `Content-Type`.
   ///              Defaults to `nil`.
   ///   - body: The value of this field.
   ///   - converter: The converter to use when encoding the field.
   public init(
      name: String,
      fileName: String? = nil,
      headers: [String: String]? = nil,
      body: Body,
      converter: some BodyConverter<Body>
   ) throws {
      self.name = name
      self.fileName = fileName
      self.headers = headers
      self.converter = converter
      self.body = body
   }

   // MARK: - BodyPart

   /// Writes the part's headers and encodes the field value.
   ///
   /// - Returns: The headers, a blank line and the encoded field value.
   /// - Throws:  The converter's error if encoding fails.
   public func toBodyPartData() throws -> Data {
      var formData = Data()

      var contentDisposition = #"Content-Disposition: form-data; name="\#(name)""#
      if let fileName {
         contentDisposition += #"; filename="\#(fileName)""#
      }
      contentDisposition += "\r\n"
      formData.append(contentDisposition)

      let contentType = "Content-Type: \(converter.contentType)\r\n"
      formData.append(contentType)

      if let headers {
         for (key, value) in headers.sorted(by: { lhs, rhs in lhs.key < rhs.key }) {
            let headerString = "\(key): \(value)\r\n"
            formData.append(headerString)
         }
      }

      formData.append("\r\n")
      try formData.append(converter.convert(body))

      return formData
   }
}
