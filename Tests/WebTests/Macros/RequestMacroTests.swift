//
//  RequestMacroTests.swift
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

#if canImport(WebMacros)

import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import Testing
import WebMacros

private let methods = [
   "CONNECT", "DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT", "TRACE"
]
private let requestMacros: [String: Macro.Type] = Dictionary(
   uniqueKeysWithValues: methods.map { ($0, RequestMacro.self) }
)

@Suite("Request macro expansion")
struct RequestMacroTests {
   @Test("Each HTTP method uses the corresponding verb", arguments: methods)
   func httpMethod(_ method: String) {
      checkRequest(method: method)
   }

   @Test("Converts response types", arguments: [
      ("Response", "AsIsResponseConverter"),
      ("Web::Response", "AsIsResponseConverter"),
      ("Data", "DataResponseConverter"),
      ("Foundation::Data", "DataResponseConverter"),
      ("Void", "EmptyResponseConverter"),
      ("()", "EmptyResponseConverter"),
      ("String", "StringResponseConverter"),
      ("Swift::String", "StringResponseConverter"),
      ("UIImage", "ImageResponseConverter"),
      ("UIKit::UIImage", "ImageResponseConverter"),
      ("Bool", "JSONDecoderResponseConverter"),
      ("Int?", "JSONDecoderResponseConverter"),
      ("[Double]", "JSONDecoderResponseConverter"),
      ("API.Int", "JSONDecoderResponseConverter"),
      ("Decimal", "JSONDecoderResponseConverter"),
      ("Foundation::Decimal", "JSONDecoderResponseConverter"),
      ("Model::CGFloat", "JSONDecoderResponseConverter"),
      ("[Item]", "JSONDecoderResponseConverter"),
      ("[String: Item]", "JSONDecoderResponseConverter"),
      ("API.Data", "JSONDecoderResponseConverter"),
      ("Page<Item>", "JSONDecoderResponseConverter"),
      ("Item?", "JSONDecoderResponseConverter")
   ])
   func responseType(type: String, converter: String) {
      checkRequest(success: type, converter: converter)
   }

   @Test("Chooses the number converter for scalar numeric types", arguments: [
      "Int", "Int8", "Int16", "Int32", "Int64", "Int128",
      "UInt", "UInt8", "UInt16", "UInt32", "UInt64", "UInt128",
      "Float", "Float16", "Float32", "Float64", "Double", "Swift::Int", "Swift::Double",
      "CGFloat", "Foundation::CGFloat",
      "CoreFoundation::CGFloat", "CoreGraphics::CGFloat"
   ])
   func numericResponse(type: String) {
      checkRequest(success: type, converter: "NumberResponseConverter")
   }

   @Test("Uses a valid access level for protocol witnesses", arguments: [
      ("open class", "public "),
      ("public final class", "public "),
      ("package struct", "package "),
      ("internal struct", ""),
      ("fileprivate struct", ""),
      ("private struct", ""),
      ("struct", "")
   ])
   func accessControl(declaration: String, access: String) {
      checkRequest(declaration: declaration, access: access)
   }

   @Test("Respects both custom converters and preserves the body converter expression")
   func customConverters() {
      let declaration = """
         struct Upload {
            @Body(JSONEncoderBodyConverter<Item>(encoder: makeEncoder()))
            let item: Item
            var successObjectResponseConverter: any ResponseConverter<Item> { ItemConverter() }
            var errorObjectResponseConverter: any ResponseConverter<APIError> { ErrorConverter() }
         }
         """
      assertMacroExpansion(
         """
         @POST<Item, APIError>("items")
         \(declaration)
         """,
         expandedSource: """
         \(declaration)

         extension Upload: Web::Request {
            typealias SuccessObject = Item
            typealias ErrorObject = APIError
            func toURLRequest(
               with baseURL: Foundation::URL?
            ) throws -> Foundation::URLRequest {
               let path: String = "items"
               let query: [String: any Sendable] = [:]
               let url = try Foundation::URL(path: path, baseURL: baseURL, query: query)
               let headers: [String: String] = [:]
               return try Foundation::URLRequest(
                  url: url,
                  method: Web::Method("POST"),
                  headers: headers,
                  body: self.item,
                  converter: JSONEncoderBodyConverter<Item>(encoder: makeEncoder())
               )
            }
         }
         """,
         macros: requestMacros,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Chooses a converter for the wrapped type and skips it for nil", arguments: [
      ("@Body", "String?", "Web::StringBodyConverter()"),
      ("@Body", "Swift::Optional<Swift::String>", "Web::StringBodyConverter()"),
      ("@Body", "Optional<[Item]>", "Web::JSONEncoderBodyConverter<[Item]>()"),
      ("@Body", "Page<Item>?", "Web::JSONEncoderBodyConverter<Page<Item>>()"),
      ("@Body", "Item!", "Web::JSONEncoderBodyConverter<Item>()"),
      ("@Body(makeConverter())", "Item?", "makeConverter()")
   ])
   func optionalBody(attribute: String, type: String, converter: String) {
      var macros = requestMacros
      macros["Body"] = BodyMacro.self
      assertMacroExpansion(
         """
         @POST<Void, APIError>("items")
         struct Upload {
            \(attribute) let payload: \(type)
         }
         """,
         expandedSource: """
         struct Upload {
            let payload: \(type)
         }

         extension Upload: Web::Request {
            typealias SuccessObject = Void
            typealias ErrorObject = APIError
            var successObjectResponseConverter: any Web::ResponseConverter<Void> {
               Web::EmptyResponseConverter()
            }
            var errorObjectResponseConverter: any Web::ResponseConverter<APIError> {
               Web::JSONDecoderResponseConverter()
            }
            func toURLRequest(
               with baseURL: Foundation::URL?
            ) throws -> Foundation::URLRequest {
               let path: String = "items"
               let query: [String: any Sendable] = [:]
               let url = try Foundation::URL(path: path, baseURL: baseURL, query: query)
               let headers: [String: String] = [:]
               if let body = self.payload {
                  return try Foundation::URLRequest(
                     url: url,
                     method: Web::Method("POST"),
                     headers: headers,
                     body: body,
                     converter: \(converter)
                  )
               }
               return Foundation::URLRequest(
                  url: url,
                  method: Web::Method("POST"),
                  headers: headers
               )
            }
         }
         """,
         macros: macros,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Generates code for all parameter macros together")
   func allParameters() {
      var macros = requestMacros
      macros["Headers"] = HeadersMacro.self
      macros["Path"] = PathMacro.self
      macros["Query"] = QueryMacro.self
      macros["Header"] = HeaderMacro.self
      macros["Body"] = BodyMacro.self
      assertMacroExpansion(
         """
         @POST<Item, APIError>("items/:id")
         @Headers(["Accept": "application/json"])
         struct Update {
            @Path("id") let itemID: Int
            @Query let query: String?
            @Query let page = 2
            @Header("Version") let version: String
            @Body let payload: Page<Item>
         }
         """,
         expandedSource: """
         struct Update {
            let itemID: Int
            let query: String?
            let page = 2
            let version: String
            let payload: Page<Item>
         }

         extension Update: Web::Request {
            typealias SuccessObject = Item
            typealias ErrorObject = APIError
            var successObjectResponseConverter: any Web::ResponseConverter<Item> {
               Web::JSONDecoderResponseConverter()
            }
            var errorObjectResponseConverter: any Web::ResponseConverter<APIError> {
               Web::JSONDecoderResponseConverter()
            }
            func toURLRequest(
               with baseURL: Foundation::URL?
            ) throws -> Foundation::URLRequest {
               let path: String = try [
                  "items/",
                  Web::URLEncoder.encodePathSegment(String(describing: self.itemID))
               ].joined()
               var query: [String: any Sendable] = [:]
               if let value = self.query {
                  query["query"] = value
               }
               query["page"] = self.page
               let url = try Foundation::URL(path: path, baseURL: baseURL, query: query)
               var headers: [String: String] = ["Accept": "application/json"]
               headers["Version"] = self.version
               return try Foundation::URLRequest(
                  url: url,
                  method: Web::Method("POST"),
                  headers: headers,
                  body: self.payload,
                  converter: Web::JSONEncoderBodyConverter<Page<Item>>()
               )
            }
         }
         """,
         diagnostics: [
            DiagnosticSpec(
               id: .init(domain: "WebMacros", id: "constantQuery"),
               message: "Consider moving a constant query item to the request path",
               line: 6,
               column: 4,
               severity: .remark
            )
         ],
         macros: macros,
         indentationWidth: .spaces(3)
      )
   }
}

private func checkRequest(
   method: String = "GET",
   success: String = "Item",
   converter: String = "JSONDecoderResponseConverter",
   declaration: String = "struct",
   access: String = ""
) {
   assertMacroExpansion(
      """
      @\(method)<\(success), APIError>("items")
      \(declaration) Fetch {}
      """,
      expandedSource: """
      \(declaration) Fetch {}

      extension Fetch: Web::Request {
         \(access)typealias SuccessObject = \(success)
         \(access)typealias ErrorObject = APIError
         \(access)var successObjectResponseConverter: any Web::ResponseConverter<\(success)> {
            Web::\(converter)()
         }
         \(access)var errorObjectResponseConverter: any Web::ResponseConverter<APIError> {
            Web::JSONDecoderResponseConverter()
         }
         \(access)func toURLRequest(
            with baseURL: Foundation::URL?
         ) throws -> Foundation::URLRequest {
            let path: String = "items"
            let query: [String: any Sendable] = [:]
            let url = try Foundation::URL(path: path, baseURL: baseURL, query: query)
            let headers: [String: String] = [:]
            return Foundation::URLRequest(
               url: url,
               method: Web::Method("\(method)"),
               headers: headers
            )
         }
      }
      """,
      macros: requestMacros,
      indentationWidth: .spaces(3)
   )
}

#endif
