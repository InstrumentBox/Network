//
//  RequestDescription.swift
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

import SwiftDiagnostics
import SwiftSyntax
import SwiftSyntaxBuilder

/// Collects the annotated properties once, independently of how the extension is rendered.
struct RequestDescription {
   let method: String
   let access: String
   let success: TypeSyntax
   let error: TypeSyntax
   let path: RequestPath
   let properties: Set<String>
   let query: [RequestParameter]
   let headers: [RequestParameter]
   let defaultHeaders: ExprSyntax?
   let body: RequestParameter?

   var hasDynamicQuery: Bool {
      path.expression.stringValue == nil || query.contains { $0.key.stringValue == nil }
   }

   var hasDynamicHeaders: Bool {
      defaultHeaders?.is(DictionaryExprSyntax.self) == false
         || dynamicHeaderElements != nil
         || headers.contains { $0.key.stringValue == nil }
   }

   var dynamicHeaderElements: DictionaryElementListSyntax? {
      guard
         case .elements(let elements) = defaultHeaders?.as(DictionaryExprSyntax.self)?.content,
         elements.contains(where: { $0.key.stringValue == nil })
      else {
         return nil
      }
      return elements
   }

   init?(attribute: AttributeSyntax, declaration: some DeclGroupSyntax) throws {
      let arguments = attribute.attributeName.as(IdentifierTypeSyntax.self)?.genericArgumentClause
         ?? attribute.attributeName.as(MemberTypeSyntax.self)?.genericArgumentClause
      guard
         let types = arguments?.arguments, types.count == 2,
         case let .type(success)? = types.first?.argument,
         case let .type(error)? = types.last?.argument,
         let pathExpression = attribute.firstArgument
      else {
         throw MacroIssue.invalidRequestArguments.error(at: attribute)
      }

      method = attribute.macroName
      self.success = success.trimmed
      self.error = error.trimmed
      access = Self.accessModifier(of: declaration)
      defaultHeaders = try Self.headers(in: declaration)

      var instanceProperties: [String: VariableDeclSyntax] = [:]
      var parameters: [ParameterKind: [RequestParameter]] = [:]
      for member in declaration.memberBlock.members {
         guard let variable = member.decl.as(VariableDeclSyntax.self) else { continue }
         for binding in variable.bindings where variable.typeModifier == nil {
            if let pattern = binding.pattern.as(IdentifierPatternSyntax.self) {
               let name = pattern.identifier.identifier?.name ?? pattern.identifier.text
               instanceProperties[name] = variable
            }
         }

         for case .attribute(let marker) in variable.attributes where marker.isWebAttribute {
            guard let kind = ParameterKind(rawValue: marker.macroName) else { continue }
            // The peer macro reports this error. Don't emit an invalid extension as well.
            guard
               kind.diagnostic(in: variable, attribute: marker)?.diagMessage.severity != .error,
               let binding = variable.bindings.first,
               let property = binding.pattern.as(IdentifierPatternSyntax.self)?.identifier
            else {
               return nil
            }

            let field = RequestParameter(
               attribute: marker,
               property: property.trimmed,
               type: binding.typeAnnotation?.type.trimmed
            )
            parameters[kind, default: []].append(field)
         }
      }

      properties = Set(instanceProperties.keys)
      path = try RequestPath(
         expression: pathExpression,
         parameters: parameters[.path] ?? [],
         instanceProperties: instanceProperties
      )
      query = parameters[.query] ?? []
      headers = parameters[.header] ?? []
      body = try Self.body(in: parameters[.body] ?? [])
      try validateQuery()
      try validateHeaders()
   }

   private static func accessModifier(of declaration: some DeclGroupSyntax) -> String {
      for modifier in declaration.modifiers {
         switch modifier.name.text {
            case "open", "public": return "public "
            case "package": return "package "
            default: continue
         }
      }
      return ""
   }

   private static func headers(in declaration: some DeclGroupSyntax) throws -> ExprSyntax? {
      var result: ExprSyntax?
      for case .attribute(let attribute) in declaration.attributes where attribute.isWebAttribute {
         guard attribute.macroName == "Headers" else { continue }
         guard result == nil else {
            throw MacroIssue.duplicateHeaders.error(at: attribute)
         }
         result = attribute.firstArgument
      }
      return result
   }

   private static func body(in fields: [RequestParameter]) throws -> RequestParameter? {
      guard let body = fields.first else { return nil }
      if let duplicate = fields.dropFirst().first {
         throw MacroIssue.duplicateBody.error(at: duplicate.attribute)
      }
      guard body.type != nil || body.attribute.firstArgument != nil else {
         throw MacroIssue.missingBodyType.error(at: body.attribute)
      }
      return body
   }

   private func validateQuery() throws {
      var names = path.queryNames
      for field in query {
         if let name = field.key.stringValue, !names.insert(name).inserted {
            throw MacroIssue.duplicateQuery(name).error(at: field.attribute)
         }
      }
   }

   private func validateHeaders() throws {
      var names: Set<String> = []
      if case .elements(let elements) = defaultHeaders?.as(DictionaryExprSyntax.self)?.content {
         for element in elements {
            if let name = element.key.stringValue, !names.insert(name.lowercased()).inserted {
               throw MacroIssue.duplicateHeader(name).error(at: element.key)
            }
         }
      }
      for field in headers {
         if let name = field.key.stringValue, !names.insert(name.lowercased()).inserted {
            throw MacroIssue.duplicateHeader(name).error(at: field.attribute)
         }
      }
   }
}

struct RequestParameter {
   let attribute: AttributeSyntax
   let property: TokenSyntax
   let type: TypeSyntax?

   var key: ExprSyntax {
      attribute.firstArgument ?? ExprSyntax(literal: property.identifier?.name ?? property.text)
   }
}
