//
//  RequestMacro.swift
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

import SwiftSyntax
import SwiftSyntaxMacros

public struct RequestMacro: ExtensionMacro {
   public static func expansion(
      of node: AttributeSyntax,
      attachedTo declaration: some DeclGroupSyntax,
      providingExtensionsOf type: some TypeSyntaxProtocol,
      conformingTo protocols: [TypeSyntax],
      in context: some MacroExpansionContext
   ) throws -> [ExtensionDeclSyntax] {
      let methods = declaration.requestAttributes
      if let first = methods.first, let duplicate = methods.dropFirst().first {
         // Swift passes the attribute and declaration as separate syntax trees.
         let current = context.location(of: node)
         let original = context.location(of: first)
         if current?.line.description == original?.line.description,
            current?.column.description == original?.column.description {
            throw MacroIssue.duplicateMethod.error(at: duplicate)
         }
         return []
      }

      guard declaration.is(ClassDeclSyntax.self) || declaration.is(StructDeclSyntax.self) else {
         context.diagnose(MacroIssue.invalidRequestType(declaration, macroName: node.macroName))
         return []
      }

      guard let request = try RequestDescription(attribute: node, declaration: declaration) else {
         return []
      }
      let generator = RequestGenerator(request: request, context: context)
      return [try generator.makeExtension(for: type)]
   }
}
