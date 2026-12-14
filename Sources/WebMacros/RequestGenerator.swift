//
//  RequestGenerator.swift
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

import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

struct RequestGenerator {
   let request: RequestDescription
   let context: any MacroExpansionContext

   func makeExtension(for type: some TypeSyntaxProtocol) throws -> ExtensionDeclSyntax {
      let access = request.access
      return try ExtensionDeclSyntax("extension \(type): Web::Request") {
         try TypeAliasDeclSyntax("\(raw: access)typealias SuccessObject = \(request.success)")
         try TypeAliasDeclSyntax("\(raw: access)typealias ErrorObject = \(request.error)")
         if !request.properties.contains("successObjectResponseConverter") {
            try converter(named: "successObjectResponseConverter", for: request.success)
         }
         if !request.properties.contains("errorObjectResponseConverter") {
            try converter(named: "errorObjectResponseConverter", for: request.error)
         }
         try makeURLRequestFunction()
      }
   }

   private func makeURLRequestFunction() throws -> FunctionDeclSyntax {
      let names = LocalNames(request: request, context: context)
      let base = names.baseURL
      let path = names.path
      let url = names.url
      let query = names.query

      return try FunctionDeclSyntax(
         """
         \(raw: request.access)func toURLRequest(
            with \(base): Foundation::URL?
         ) throws -> Foundation::URLRequest
         """
      ) {
         try VariableDeclSyntax("let \(path): String = \(pathExpression)")
         try dictionary(.query, names: names)
         try VariableDeclSyntax(
            "let \(url) = try Foundation::URL(path: \(path), baseURL: \(base), query: \(query))"
         )
         try dictionary(.headers, names: names)
         try requestStatements(names: names)
      }
   }

   private func requestStatements(names: LocalNames) throws -> CodeBlockItemListSyntax {
      let withoutBody = StmtSyntax(
         """
         return Foundation::URLRequest(
            url: \(names.url),
            method: Web::Method(\(literal: request.method)),
            headers: \(names.headers)
         )
         """
      )
      guard let body = request.body else {
         return CodeBlockItemListSyntax { withoutBody }
      }

      func withBody(_ value: ExprSyntax, as type: TypeSyntax?) -> StmtSyntax {
         let converter = body.attribute.firstArgument?.trimmed ?? bodyConverter(for: type)
         return StmtSyntax(
            """
            return try Foundation::URLRequest(
               url: \(names.url),
               method: Web::Method(\(literal: request.method)),
               headers: \(names.headers),
               body: \(value),
               converter: \(converter)
            )
            """
         )
      }

      let property = ExprSyntax("self.\(body.property)")
      return try CodeBlockItemListSyntax {
         if let wrapped = body.type?.optionalWrappedType {
            try IfExprSyntax("if let \(names.body) = \(property)") {
               withBody("\(names.body)", as: wrapped)
            }
            withoutBody
         } else {
            withBody(property, as: body.type)
         }
      }
   }

   private var pathExpression: ExprSyntax {
      guard !request.path.parts.isEmpty else { return request.path.expression.trimmed }

      let components = ArrayExprSyntax(rightSquare: .rightSquareToken(leadingTrivia: .newline)) {
         for part in request.path.parts {
            switch part {
               case .text(let text):
                  ArrayElementSyntax(leadingTrivia: .newline, expression: ExprSyntax(literal: text))
               case .parameter(let property):
                  let value = ExprSyntax("String(describing: self.\(property))")
                  let encoded = ExprSyntax("Web::URLEncoder.encodePathSegment(\(value))")
                  ArrayElementSyntax(leadingTrivia: .newline, expression: encoded)
            }
         }
      }
      return "try \(components).joined()"
   }

   private func converter(named name: String, for type: TypeSyntax) throws -> VariableDeclSyntax {
      let access = request.access
      return try VariableDeclSyntax(
         "\(raw: access)var \(raw: name): any Web::ResponseConverter<\(type)>"
      ) {
         CodeBlockItemSyntax("\(responseConverter(for: type))")
      }
   }

   private func responseConverter(for type: TypeSyntax) -> ExprSyntax {
      if type.isString { return "Web::StringResponseConverter()" }
      if type.isSwiftNumber { return "Web::NumberResponseConverter()" }
      if type.as(TupleTypeSyntax.self)?.elements.isEmpty == true {
         return "Web::EmptyResponseConverter()"
      }

      // Qualified types such as Model.Data must not select Foundation's converter.
      let identifier = type.as(IdentifierTypeSyntax.self)
      let member = type.as(MemberTypeSyntax.self)
      let module = identifier?.moduleSelector?.moduleName.text
         ?? member?.baseType.trimmedDescription
      let name = identifier?.name.text ?? member?.name.text
      switch (module, name) {
         case (nil, "Response"), ("Web", "Response"): return "Web::AsIsResponseConverter()"
         case (nil, "Data"), ("Foundation", "Data"): return "Web::DataResponseConverter()"
         case (nil, "Void"), ("Swift", "Void"): return "Web::EmptyResponseConverter()"
         case (nil, "UIImage"), ("UIKit", "UIImage"): return "Web::ImageResponseConverter()"
         case (nil, "CGFloat"), ("Foundation", "CGFloat"),
            ("CoreFoundation", "CGFloat"), ("CoreGraphics", "CGFloat"):
            return "Web::NumberResponseConverter()"
         default: return "Web::JSONDecoderResponseConverter()"
      }
   }

   private func bodyConverter(for type: TypeSyntax?) -> ExprSyntax {
      if let type, !type.isString {
         return "Web::JSONEncoderBodyConverter<\(type)>()"
      }
      return "Web::StringBodyConverter()"
   }
}

// MARK: - Parameter dictionaries

extension RequestGenerator {
   private enum DictionaryKind {
      case query
      case headers
   }

   private func dictionary(
      _ kind: DictionaryKind,
      names: LocalNames
   ) throws -> CodeBlockItemListSyntax {
      let isQuery = kind == .query
      let fields = isQuery ? request.query : request.headers
      let name = isQuery ? names.query : names.headers
      let valueType: TypeSyntax = isQuery ? "any Sendable" : "String"
      let elements = isQuery ? nil : request.dynamicHeaderElements
      let binding = fields.isEmpty && elements == nil ? "let" : "var"
      let defaults = isQuery || elements != nil ? nil : request.defaultHeaders?.trimmed
      let initial: ExprSyntax = defaults ?? "[:]"
      let checkNames = isQuery ? request.hasDynamicQuery : request.hasDynamicHeaders
      let seen = context.makeUniqueName("seen")

      return try CodeBlockItemListSyntax {
         try VariableDeclSyntax(
            "\(raw: binding) \(name): [String: \(valueType)] = \(initial)"
         )
         if checkNames {
            try VariableDeclSyntax("var \(seen): Set<String> = []")
            if isQuery {
               let path = names.path
               let items = ExprSyntax("Foundation::URLComponents(string: \(path))?.queryItems")
               try ForStmtSyntax("for item in \(items) ?? []") {
                  try checkDuplicate("item.name", in: seen, kind: kind)
               }
            } else if let elements {
               // A dictionary literal would trap on identical keys before we could check them.
               for element in elements {
                  let key = context.makeUniqueName("key")
                  try VariableDeclSyntax("let \(key): String = \(element.key.trimmed)")
                  try checkDuplicate("\(key)", in: seen, kind: kind)
                  CodeBlockItemSyntax("\(name)[\(key)] = \(element.value.trimmed)")
               }
            } else if defaults != nil {
               try ForStmtSyntax("for key in \(name).keys") {
                  try checkDuplicate("key", in: seen, kind: kind)
               }
            }
         }
         for field in fields {
            let key = field.key.trimmed
            if checkNames {
               let keyName = context.makeUniqueName("key")
               try VariableDeclSyntax("let \(keyName): String = \(key)")
               try checkDuplicate("\(keyName)", in: seen, kind: kind)
               try assignment(field, to: name, key: "\(keyName)")
            } else {
               try assignment(field, to: name, key: key)
            }
         }
      }
   }

   private func checkDuplicate(
      _ key: ExprSyntax,
      in names: TokenSyntax,
      kind: DictionaryKind
   ) throws -> IfExprSyntax {
      let normalized: ExprSyntax = kind == .query ? key : "\(key).lowercased()"
      let error = kind == .query ? "duplicateQueryItem" : "duplicateHeader"
      return try IfExprSyntax("if !\(names).insert(\(normalized)).inserted") {
         StmtSyntax("throw Web::RequestParameterError.\(raw: error)(\(key))")
      }
   }

   private func assignment(
      _ field: RequestParameter,
      to name: TokenSyntax,
      key: ExprSyntax
   ) throws -> CodeBlockItemListSyntax {
      try CodeBlockItemListSyntax {
         if field.type?.optionalWrappedType != nil {
            try IfExprSyntax("if let value = self.\(field.property)") {
               CodeBlockItemSyntax("\(name)[\(key)] = value")
            }
         } else {
            CodeBlockItemSyntax("\(name)[\(key)] = self.\(field.property)")
         }
      }
   }
}

// Keep readable names unless a user-supplied expression already references the identifier.
private struct LocalNames {
   let baseURL: TokenSyntax
   let path: TokenSyntax
   let query: TokenSyntax
   let url: TokenSyntax
   let headers: TokenSyntax
   let body: TokenSyntax

   init(request: RequestDescription, context: some MacroExpansionContext) {
      let fields = request.query + request.headers
      let expressions = fields.compactMap { $0.attribute.firstArgument } + [
         request.path.expression, request.defaultHeaders, request.body?.attribute.firstArgument
      ].compactMap { $0 }
      let identifiers = Set(expressions.flatMap {
         $0.tokens(viewMode: .sourceAccurate).compactMap { $0.identifier?.name }
      })
      func local(_ name: String) -> TokenSyntax {
         identifiers.contains(name) ? context.makeUniqueName(name) : .identifier(name)
      }
      baseURL = local("baseURL")
      path = local("path")
      query = local("query")
      url = local("url")
      headers = local("headers")
      body = local("body")
   }
}
