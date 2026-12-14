//
//  MacroFix.swift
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

struct MacroFix: SwiftDiagnostics::FixItMessage {
   let fixItID: MessageID
   let message: String

   // MARK: - Init

   private init(_ id: String, _ message: String) {
      fixItID = MessageID(domain: "WebMacros", id: id)
      self.message = message
   }

   // MARK: - Fixes

   static func replaceEnum(_ keyword: TokenSyntax) -> FixIt {
      .replace(
         message: MacroFix("replaceEnum", "Replace 'enum' with 'struct'"),
         oldNode: keyword,
         newNode: keyword.with(\.tokenKind, .keyword(.struct))
      )
   }

   static func removeModifier(_ keyword: TokenSyntax) -> FixIt {
      MacroFix("removeModifier", "Remove '\(keyword.text)'").removing(keyword)
   }

   static func removeAttribute(_ attribute: AttributeSyntax) -> FixIt {
      MacroFix("removeAttribute", "Remove '@\(attribute.macroName)'").removing(attribute)
   }

   static func addPath(_ property: VariableDeclSyntax) -> FixIt? {
      guard
         property.attributes.isEmpty,
         property.bindings.count == 1,
         let binding = property.bindings.first,
         binding.accessorBlock == nil,
         let type = binding.typeAnnotation?.type,
         type.optionalWrappedType == nil
      else {
         return nil
      }
      let start = property.positionAfterSkippingLeadingTrivia
      return FixIt(
         message: MacroFix("addPath", "Add '@Path' to '\(binding.pattern.trimmed)'"),
         changes: [.replaceText(range: start..<start, with: "@Path ", in: Syntax(property))]
      )
   }

   static func makeNonOptional(_ type: TypeSyntax) -> FixIt {
      var replacement = type
      while let wrapped = replacement.optionalWrappedType {
         replacement = wrapped
      }
      return MacroFix("makeNonOptional", "Make the type non-optional")
         .replacing(type, with: replacement)
   }

   static func useString(_ type: TypeSyntax) -> FixIt {
      let string = IdentifierTypeSyntax(name: .identifier("String"))
      let replacement = type.optionalWrappedType == nil
         ? TypeSyntax(string)
         : TypeSyntax(OptionalTypeSyntax(wrappedType: string))
      return MacroFix("useString", "Replace the type with '\(replacement)'")
         .replacing(type, with: replacement)
   }

   private func replacing(_ type: TypeSyntax, with replacement: TypeSyntax) -> FixIt {
      .replace(
         message: self,
         oldNode: type,
         newNode: replacement
            .with(\.leadingTrivia, type.leadingTrivia)
            .with(\.trailingTrivia, type.trailingTrivia)
      )
   }

   private func removing(_ node: some SyntaxProtocol) -> FixIt {
      // Retain the indentation of an inline declaration and any comments next to the removed token.
      let nextToken = node.nextToken(viewMode: .sourceAccurate)
      let onOwnLine = node.leadingTrivia.allSatisfy(\.isWhitespace)
         && node.trailingTrivia.allSatisfy(\.isWhitespace)
         && nextToken?.leadingTrivia.contains(where: \.isNewline) == true
      let start = onOwnLine ? node.position : node.positionAfterSkippingLeadingTrivia
      let spaces = Trivia(pieces: node.trailingTrivia.prefix(while: \.isSpaceOrTab))
      let end = node.endPositionBeforeTrailingTrivia + spaces.sourceLength
      return FixIt(
         message: self,
         changes: [.replaceText(range: start..<end, with: "", in: Syntax(node))]
      )
   }
}
