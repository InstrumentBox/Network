//
//  MacroIssue.swift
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

enum MacroIssue: SwiftDiagnostics::DiagnosticMessage {
   case invalidRequestType(String)
   case invalidRequestArguments
   case duplicateMethod
   case literalRequired(String)
   case propertyOnly(String)
   case instanceOnly(String)
   case singleBinding(String)
   case nonOptional(String)
   case headerType
   case constantHeader
   case constantQuery
   case duplicatePathSegment(String)
   case duplicatePathParameter(String)
   case missingPathParameter(String)
   case unusedPathParameter(String)
   case duplicateQuery(String)
   case duplicateHeader(String)
   case duplicateHeaders
   case duplicateBody
   case missingBodyType

   var severity: DiagnosticSeverity {
      if case .constantQuery = self {
         return .remark
      }
      return .error
   }

   var diagnosticID: MessageID {
      MessageID(domain: "WebMacros", id: details.id)
   }

   var message: String {
      details.message
   }

   private var details: (id: String, message: String) {
      switch self {
         case .invalidRequestType(let name):
            ("invalidRequestType", "@\(name) can only be applied to a struct or class")
         case .invalidRequestArguments:
            ("invalidRequestArguments", "Expected a success type, an error type and a path")
         case .duplicateMethod:
            ("duplicateMethod", "A request can have only one HTTP method")
         case .literalRequired(let subject):
            ("literalRequired", "\(subject) must be a string literal")
         case .propertyOnly(let name):
            ("propertyOnly", "@\(name) can only be applied to a property")
         case .instanceOnly(let name):
            ("instanceOnly", "@\(name) requires an instance property")
         case .singleBinding(let name):
            ("singleBinding", "@\(name) requires a single property")
         case .nonOptional(let name):
            ("nonOptional", "@\(name) requires a non-optional type")
         case .headerType:
            ("headerType", "@Header requires a String or String? property")
         case .constantHeader:
            ("constantHeader", "Use @Headers on the request for initialized or computed headers")
         case .constantQuery:
            ("constantQuery", "Consider moving a constant query item to the request path")
         case .duplicatePathSegment(let name):
            ("duplicatePathSegment", "Duplicate path segment ':\(name)'")
         case .duplicatePathParameter(let name):
            ("duplicatePathParameter", "Duplicate @Path parameter '\(name)'")
         case .missingPathParameter(let name):
            ("missingPathParameter", "Missing @Path parameter for ':\(name)'")
         case .unusedPathParameter(let name):
            ("unusedPathParameter", "No path segment matches @Path parameter '\(name)'")
         case .duplicateQuery(let name):
            ("duplicateQuery", "Duplicate query item '\(name)'")
         case .duplicateHeader(let name):
            ("duplicateHeader", "Duplicate header '\(name)'")
         case .duplicateHeaders:
            ("duplicateHeaders", "A request can have at most one @Headers attribute")
         case .duplicateBody:
            ("duplicateBody", "A request can have at most one @Body parameter")
         case .missingBodyType:
            (
               "missingBodyType",
               "Specify the body type or provide a converter with @Body(converter)"
            )
      }
   }

   func error(at node: some SyntaxProtocol, fixIt: FixIt? = nil) -> DiagnosticsError {
      if let fixIt {
         let diagnostic = Diagnostic(node: node, message: self, fixIt: fixIt)
         return DiagnosticsError(diagnostics: [diagnostic])
      }
      return DiagnosticsError(diagnostics: [diagnostic(at: node)])
   }

   func diagnostic(at node: some SyntaxProtocol) -> Diagnostic {
      switch self {
         case .duplicateMethod, .duplicateBody, .duplicateHeaders, .duplicatePathParameter,
            .unusedPathParameter, .duplicateHeader, .duplicateQuery:
            if let attribute = node.as(AttributeSyntax.self) {
               return Diagnostic(
                  node: attribute,
                  message: self,
                  fixIt: MacroFix.removeAttribute(attribute)
               )
            }
         default:
            break
      }
      return Diagnostic(node: node, message: self)
   }

   static func invalidRequestType(
      _ declaration: some DeclSyntaxProtocol,
      macroName: String
   ) -> Diagnostic {
      let issue = MacroIssue.invalidRequestType(macroName)
      guard let enumeration = declaration.as(EnumDeclSyntax.self) else {
         return issue.diagnostic(at: declaration)
      }
      let keyword = enumeration.enumKeyword
      guard
         enumeration.inheritanceClause == nil,
         !enumeration.memberBlock.members.contains(where: { $0.decl.is(EnumCaseDeclSyntax.self) })
      else {
         return issue.diagnostic(at: keyword)
      }
      return Diagnostic(node: keyword, message: issue, fixIt: MacroFix.replaceEnum(keyword))
   }
}
