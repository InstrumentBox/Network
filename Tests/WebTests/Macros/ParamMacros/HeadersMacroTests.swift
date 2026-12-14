//
//  HeadersMacroTests.swift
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

private let testMacros: [String: Macro.Type] = [
   "Headers": HeadersMacro.self
]

@Suite("@Headers")
struct HeadersMacroTests {
   @Test("Accepts a class or struct", arguments: ["class Example {}", "struct Example {}"])
   func requestType(declaration: String) {
      assertMacroExpansion(
         "@Headers([:])\n\(declaration)",
         expandedSource: declaration,
         macros: testMacros
      )
   }

   @Test("Requires a class or struct", arguments: [
      "actor Example {}",
      "let headers: Any",
      "var headers: Any",
      "protocol Example {}",
      "typealias Alias = Example",
      "func example() {}",
      "init() {}",
      "deinit {}"
   ])
   func invalidRequestType(declaration: String) {
      assertMacroExpansion(
         "@Headers([:])\n\(declaration)",
         expandedSource: declaration,
         diagnostics: [
            DiagnosticSpec(
               id: .init(domain: "WebMacros", id: "invalidRequestType"),
               message: "@Headers can only be applied to a struct or class",
               line: 1,
               column: 1
            )
         ],
         macros: testMacros
      )
   }

   @Test("Replaces the enum keyword without touching modifiers or comments")
   func replaceEnumWithStruct() {
      assertMacroExpansion(
         """
         @Headers(["Accept": "application/json"])
         public enum /* Request */ Example {
            let value: String
         }
         """,
         expandedSource: """
         public enum /* Request */ Example {
            let value: String
         }
         """,
         diagnostics: [
            DiagnosticSpec(
               id: .init(domain: "WebMacros", id: "invalidRequestType"),
               message: "@Headers can only be applied to a struct or class",
               line: 2,
               column: 8,
               fixIts: [FixItSpec(message: "Replace 'enum' with 'struct'")]
            )
         ],
         macros: testMacros,
         fixedSource: """
         @Headers(["Accept": "application/json"])
         public struct /* Request */ Example {
            let value: String
         }
         """,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Avoids invalid replacements for enums with cases or inheritance", arguments: [
      "enum Example {\n   case get\n}",
      "enum Example: String {}"
   ])
   func noEnumFix(declaration: String) {
      assertMacroExpansion(
         "@Headers([:])\n\(declaration)",
         expandedSource: declaration,
         diagnostics: [
            DiagnosticSpec(
               id: .init(domain: "WebMacros", id: "invalidRequestType"),
               message: "@Headers can only be applied to a struct or class",
               line: 2,
               column: 1
            )
         ],
         macros: testMacros,
         indentationWidth: .spaces(3)
      )
   }
}

#endif
