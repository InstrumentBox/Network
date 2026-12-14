//
//  PropertyMacro.swift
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
import SwiftSyntaxMacros

enum ParameterKind: String {
   case path = "Path"
   case query = "Query"
   case header = "Header"
   case body = "Body"

   func diagnostic(
      in declaration: some DeclSyntaxProtocol,
      attribute: AttributeSyntax
   ) -> Diagnostic? {
      guard
         let variable = declaration.as(VariableDeclSyntax.self),
         let binding = variable.bindings.first,
         binding.pattern.is(IdentifierPatternSyntax.self)
      else {
         return MacroIssue.propertyOnly(rawValue).diagnostic(at: attribute)
      }

      if let second = variable.bindings.dropFirst().first {
         return MacroIssue.singleBinding(rawValue).diagnostic(at: second)
      }

      if let modifier = variable.typeModifier {
         return Diagnostic(
            node: modifier,
            message: MacroIssue.instanceOnly(rawValue),
            fixIt: MacroFix.removeModifier(modifier)
         )
      }

      let type = binding.typeAnnotation?.type
      let hasValue = binding.accessorBlock != nil || binding.initializer != nil
      switch self {
         case .path:
            if let type, type.optionalWrappedType != nil {
               return Diagnostic(
                  node: type,
                  message: MacroIssue.nonOptional(rawValue),
                  fixIt: MacroFix.makeNonOptional(type)
               )
            }
         case .query:
            if hasValue {
               return MacroIssue.constantQuery.diagnostic(at: attribute)
            }
         case .header:
            if hasValue {
               return MacroIssue.constantHeader.diagnostic(at: attribute)
            }
            if let type, !(type.optionalWrappedType ?? type).isString {
               return Diagnostic(
                  node: type,
                  message: MacroIssue.headerType,
                  fixIt: MacroFix.useString(type)
               )
            }
         case .body:
            break
      }
      return nil
   }
}

private protocol PropertyMacro: PeerMacro {
   static var kind: ParameterKind { get }
}

extension PropertyMacro {
   public static func expansion(
      of node: AttributeSyntax,
      providingPeersOf declaration: some DeclSyntaxProtocol,
      in context: some MacroExpansionContext
   ) throws -> [DeclSyntax] {
      if let diagnostic = kind.diagnostic(in: declaration, attribute: node) {
         context.diagnose(diagnostic)
      }
      return []
   }
}

public struct PathMacro: PropertyMacro {
   static let kind = ParameterKind.path
}

public struct QueryMacro: PropertyMacro {
   static let kind = ParameterKind.query
}

public struct HeaderMacro: PropertyMacro {
   static let kind = ParameterKind.header
}

public struct BodyMacro: PropertyMacro {
   static let kind = ParameterKind.body
}
