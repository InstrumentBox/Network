//
//  PropertyMacroTests.swift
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

#if canImport(WebMacros)

import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacroExpansion
import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import Testing
import WebMacros

private let propertyMacros: [String: Macro.Type] = [
   "Path": PathMacro.self,
   "Query": QueryMacro.self,
   "Header": HeaderMacro.self,
   "Body": BodyMacro.self
]

@Suite("Request property macros")
struct PropertyMacroTests {
   @Test("Accepts instance properties", arguments: [
      "@Path", #"@Path("id")"#,
      "@Query", #"@Query("page")"#, "@Web::Query",
      "@Header", #"@Header("Accept")"#,
      "@Body", "@Body(StringBodyConverter())"
   ], ["let", "var"])
   func instanceProperty(attribute: String, keyword: String) {
      let declaration = "\(keyword) value: String"
      assertMacroExpansion(
         "\(attribute)\n\(declaration)",
         expandedSource: declaration,
         macros: propertyMacros
      )
   }

   @Test("Requires a property with a name", arguments: propertyMacros.keys, [
      "actor Example {}",
      "class Example {}",
      "struct Example {}",
      "enum Example {}",
      "protocol Example {}",
      "typealias Alias = Example",
      "func example() {}",
      "init() {}",
      "deinit {}",
      "let (first, second) = (1, 2)"
   ])
   func requiresProperty(name: String, declaration: String) {
      assertMacroExpansion(
         "@\(name)\n\(declaration)",
         expandedSource: declaration,
         diagnostics: [
            DiagnosticSpec(
               id: .init(domain: "WebMacros", id: "propertyOnly"),
               message: "@\(name) can only be applied to a property",
               line: 1,
               column: 1
            )
         ],
         macros: propertyMacros
      )
   }

   @Test("Rejects multiple bindings in a single declaration", arguments: propertyMacros.keys)
   func singleBinding(name: String) throws {
      // assertMacroExpansion rejects multiple bindings before invoking the peer macro.
      let peer = try #require(propertyMacros[name] as? any PeerMacro.Type)
      let attribute: AttributeSyntax = "@\(raw: name)"
      let property = try VariableDeclSyntax("\(attribute) let a: String, b: String")
      let context = BasicMacroExpansionContext()
      _ = try peer.expansion(of: attribute, providingPeersOf: property, in: context)

      #expect(context.diagnostics.count == 1)
      let diagnostic = try #require(context.diagnostics.first)
      #expect(diagnostic.diagnosticID == .init(domain: "WebMacros", id: "singleBinding"))
      #expect(diagnostic.message == "@\(name) requires a single property")
      #expect(diagnostic.node.trimmedDescription == "b: String")
   }

   @Test("Removes a type modifier and preserves the access level", arguments: propertyMacros.keys, [
      ("static", "let"),
      ("static", "var"),
      ("class", "var")
   ])
   func removeTypeModifier(name: String, modifiers: (String, String)) {
      let (modifier, keyword) = modifiers
      assertMacroExpansion(
         "@\(name)\npublic \(modifier) \(keyword) value: String",
         expandedSource: "public \(modifier) \(keyword) value: String",
         diagnostics: [
            DiagnosticSpec(
               id: .init(domain: "WebMacros", id: "instanceOnly"),
               message: "@\(name) requires an instance property",
               line: 2,
               column: 8,
               fixIts: [FixItSpec(message: "Remove '\(modifier)'")]
            )
         ],
         macros: propertyMacros,
         fixedSource: "@\(name)\npublic \(keyword) value: String"
      )
   }

   @Test("Unwraps optional path and body types", arguments: ["Path", "Body"], [
      ("let", "Int?"),
      ("var", "Int?"),
      ("let", "Int!"),
      ("let", "Optional<Int>"),
      ("let", "Swift::Optional<Int>"),
      ("let", "Swift.Optional<Int>")
   ])
   func makeNonOptional(name: String, property: (String, String)) {
      let (keyword, type) = property
      let declaration = "\(keyword) value: \(type) // Required"
      assertMacroExpansion(
         "@\(name)\n\(declaration)",
         expandedSource: declaration,
         diagnostics: [
            DiagnosticSpec(
               id: .init(domain: "WebMacros", id: "nonOptional"),
               message: "@\(name) requires a non-optional type",
               line: 2,
               column: 12,
               fixIts: [FixItSpec(message: "Make the type non-optional")]
            )
         ],
         macros: propertyMacros,
         fixedSource: "@\(name)\n\(keyword) value: Int // Required"
      )
   }

   @Test("Accepts strings and optional strings as headers", arguments: [
      "String", "Swift::String", "String?", "Optional<String>", "Swift::Optional<Swift::String>",
      "Swift.String", "Swift.Optional<Swift.String>"
   ])
   func stringHeader(type: String) {
      assertMacroExpansion(
         "@Header\nlet value: \(type)",
         expandedSource: "let value: \(type)",
         macros: propertyMacros
      )
   }

   @Test("Corrects header types and preserves optionality", arguments: [
      ("Int", "String"),
      ("[String]", "String"),
      ("Int?", "String?"),
      ("Optional<Int>", "String?"),
      ("Swift::Optional<[String]>", "String?"),
      ("Other::String", "String")
   ])
   func correctHeaderType(type: String, replacement: String) {
      assertMacroExpansion(
         "@Header\nlet value: \(type)",
         expandedSource: "let value: \(type)",
         diagnostics: [
            DiagnosticSpec(
               id: .init(domain: "WebMacros", id: "headerType"),
               message: "@Header requires a String or String? property",
               line: 2,
               column: 12,
               fixIts: [FixItSpec(message: "Replace the type with '\(replacement)'")]
            )
         ],
         macros: propertyMacros,
         fixedSource: "@Header\nlet value: \(replacement)"
      )
   }

   @Test("Redirects initialized and computed headers to @Headers", arguments: [
      #"let value = "test""#,
      #"var value: String { "test" }"#
   ])
   func constantHeader(declaration: String) {
      assertMacroExpansion(
         "@Header\n\(declaration)",
         expandedSource: declaration,
         diagnostics: [
            DiagnosticSpec(
               id: .init(domain: "WebMacros", id: "constantHeader"),
               message: "Use @Headers on the request for initialized or computed headers",
               line: 1,
               column: 1
            )
         ],
         macros: propertyMacros
      )
   }

   @Test("Suggests moving constant query values to the path", arguments: [
      #"let value = "test""#,
      #"var value: String { "test" }"#
   ])
   func constantQuery(declaration: String) {
      assertMacroExpansion(
         "@Query\n\(declaration)",
         expandedSource: declaration,
         diagnostics: [
            DiagnosticSpec(
               id: .init(domain: "WebMacros", id: "constantQuery"),
               message: "Consider moving a constant query item to the request path",
               line: 1,
               column: 1,
               severity: .remark
            )
         ],
         macros: propertyMacros
      )
   }
}

#endif
