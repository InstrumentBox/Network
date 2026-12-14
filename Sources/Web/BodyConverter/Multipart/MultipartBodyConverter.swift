//
//  MultipartBodyConverter.swift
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

extension MultipartBodyConverter {
   /// The multipart media type that describes how the parts relate to each other.
   public enum ContentTypeKind: Sendable {
      /// Interchangeable representations of the same content (`multipart/alternative`).
      case alternative

      /// Named form fields and file uploads (`multipart/form-data`).
      case formData

      /// Independent parts bundled in one message (`multipart/mixed`).
      case mixed

      /// Parts that form a single resource (`multipart/related`).
      case related
   }
}

/// Combines a sequence of parts into one multipart request body.
///
/// Each converter generates a boundary string and uses it in both the body and the
/// `Content-Type` header. See <doc:Multipart> for a file upload example.
public struct MultipartBodyConverter: BodyConverter {
   private let contentTypeKind: ContentTypeKind
   private let boundary: String
   private let preamble: String?
   private let epilogue: String?

   // MARK: - Init

   /// Creates a multipart converter with a unique boundary.
   ///
   /// - Parameters:
   ///   - contentTypeKind: The multipart media type. Defaults to `.formData`.
   ///   - preamble: Text to include before the first boundary. Defaults to `"\r\n"`.
   ///   - epilogue: Text to include after the closing boundary. Defaults to `"\r\n"`.
   public init(
      contentTypeKind: ContentTypeKind = .formData,
      preamble: String? = "\r\n",
      epilogue: String? = "\r\n"
   ) {
      self.init(
         contentTypeKind: contentTypeKind,
         boundary: UUID().uuidString,
         preamble: preamble,
         epilogue: epilogue
      )
   }

   init(
      contentTypeKind: ContentTypeKind,
      boundary: String,
      preamble: String? = "\r\n",
      epilogue: String? = "\r\n"
   ) {
      self.contentTypeKind = contentTypeKind
      self.boundary = boundary
      self.preamble = preamble
      self.epilogue = epilogue
   }

   // MARK: - BodyConverter

   /// The multipart media type, including the boundary parameter.
   public var contentType: String {
      switch contentTypeKind {
         case .alternative:
            return "multipart/alternative; boundary=\(boundary)"
         case .formData:
            return "multipart/form-data; boundary=\(boundary)"
         case .mixed:
            return "multipart/mixed; boundary=\(boundary)"
         case .related:
            return "multipart/related; boundary=\(boundary)"
      }
   }

   /// Encodes the parts in order, separating them with the converter's boundary.
   ///
   /// - Parameters:
   ///   - body: The parts to include in the message.
   /// - Returns: The complete multipart body in memory.
   /// - Throws:  An error if any part fails to encode.
   public func convert(_ body: [any BodyPart]) throws -> Data {
      var bodyData = Data()

      if let preamble {
         bodyData.append(preamble)
      }

      for bodyPart in body {
         bodyData.append("--\(boundary)\r\n")
         let bodyPartData = try bodyPart.toBodyPartData()
         bodyData.append(bodyPartData)
         bodyData.append("\r\n")
      }

      bodyData.append("--\(boundary)--")

      if let epilogue {
         bodyData.append(epilogue)
      }

      return bodyData
   }
}
