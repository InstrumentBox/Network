//
//  Syntax.swift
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

import SwiftParser
import SwiftSyntax

extension DeclGroupSyntax {
   var requestAttributes: [AttributeSyntax] {
      attributes.compactMap { element in
         guard case .attribute(let attribute) = element, attribute.isWebAttribute else {
            return nil
         }
         switch attribute.macroName {
            case "CONNECT", "DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT", "TRACE":
               return attribute
            default:
               return nil
         }
      }
   }
}

extension AttributeSyntax {
   var firstArgument: ExprSyntax? {
      arguments?.as(LabeledExprListSyntax.self)?.first?.expression
   }

   var isWebAttribute: Bool {
      if let type = attributeName.as(IdentifierTypeSyntax.self) {
         return type.moduleSelector == nil || type.moduleSelector?.moduleName.text == "Web"
      }
      return attributeName.as(MemberTypeSyntax.self)?.baseType.trimmedDescription == "Web"
   }

   var macroName: String {
      if let identifier = attributeName.as(IdentifierTypeSyntax.self) {
         return identifier.name.text
      }
      return attributeName.as(MemberTypeSyntax.self)?.name.text ?? attributeName.trimmedDescription
   }
}

extension ExprSyntax {
   var stringValue: String? {
      self.as(StringLiteralExprSyntax.self)?.representedLiteralValue
   }
}

extension VariableDeclSyntax {
   var typeModifier: TokenSyntax? {
      modifiers.first { $0.name.text == "static" || $0.name.text == "class" }?.name
   }
}

extension TypeSyntax {
   var optionalWrappedType: TypeSyntax? {
      if let optional = self.as(OptionalTypeSyntax.self) {
         return optional.wrappedType
      }
      if let optional = self.as(ImplicitlyUnwrappedOptionalTypeSyntax.self) {
         return optional.wrappedType
      }
      guard let type = swiftType, type.name == "Optional",
            let arguments = type.arguments, arguments.count == 1,
            case let .type(wrapped)? = arguments.first?.argument
      else {
         return nil
      }
      return wrapped
   }

   var isString: Bool {
      swiftType?.name == "String"
   }

   var isSwiftNumber: Bool {
      guard let type = swiftType, type.arguments == nil else { return false }
      switch type.name {
         case "Int", "Int8", "Int16", "Int32", "Int64", "Int128",
            "UInt", "UInt8", "UInt16", "UInt32", "UInt64", "UInt128",
            "Float", "Float16", "Float32", "Float64", "Double":
            return true
         default:
            return false
      }
   }

   /// Match the standard spellings without treating an unrelated type as Swift::String.
   private var swiftType: (name: String, arguments: GenericArgumentListSyntax?)? {
      if let type = self.as(IdentifierTypeSyntax.self) {
         guard type.moduleSelector == nil || type.moduleSelector?.moduleName.text == "Swift" else {
            return nil
         }
         return (type.name.text, type.genericArgumentClause?.arguments)
      }
      if let type = self.as(MemberTypeSyntax.self),
         type.baseType.as(IdentifierTypeSyntax.self)?.name.text == "Swift" {
         return (type.name.text, type.genericArgumentClause?.arguments)
      }
      return nil
   }
}
