//
//  RequestDiagnosticTests.swift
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

import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import Testing
import WebMacros

private let macros: [String: Macro.Type] = ["GET": RequestMacro.self, "POST": RequestMacro.self]

@Suite("Request diagnostics")
struct RequestDiagnosticTests {
   @Test("Removes a second HTTP method without generating conflicting extensions", arguments: [
      "GET", "POST"
   ])
   func duplicateMethod(method: String) {
      let first = #"@GET<Item, APIError>("items")"#
      let second = "@\(method)<Item, APIError>(\"items\")"
      assertMacroExpansion(
         "\(first)\n\(second)\nstruct Fetch {}",
         expandedSource: "struct Fetch {}",
         diagnostics: [
            DiagnosticSpec(
               id: .init(domain: "WebMacros", id: "duplicateMethod"),
               message: "A request can have only one HTTP method",
               line: 2,
               column: 1,
               fixIts: [FixItSpec(message: "Remove '@\(method)'")]
            )
         ],
         macros: macros,
         fixedSource: "\(first)\nstruct Fetch {}",
         indentationWidth: .spaces(3)
      )
   }

   @Test("Reports an invalid request type only once when headers are present")
   func enumWithHeaders() {
      let attributes = """
         @GET<Item, APIError>("items")
         @Headers([:])
         """
      assertMacroExpansion(
         "\(attributes)\nenum Fetch {}",
         expandedSource: "enum Fetch {}",
         diagnostics: [
            DiagnosticSpec(
               message: "@GET can only be applied to a struct or class",
               line: 3,
               column: 1,
               fixIts: [FixItSpec(message: "Replace 'enum' with 'struct'")]
            )
         ],
         macros: ["GET": RequestMacro.self, "Headers": HeadersMacro.self],
         fixedSource: "\(attributes)\nstruct Fetch {}",
         indentationWidth: .spaces(3)
      )
   }

   @Test("Offers to replace an enum with a struct")
   func replaceEnum() {
      assertMacroExpansion(
         """
         @GET<Item, APIError>("items/:id")
         public enum Fetch {
            @Path let id: Int
         }
         """,
         expandedSource: """
         public enum Fetch {
            @Path let id: Int
         }
         """,
         diagnostics: [
            DiagnosticSpec(
               id: .init(domain: "WebMacros", id: "invalidRequestType"),
               message: "@GET can only be applied to a struct or class",
               line: 2,
               column: 8,
               fixIts: [FixItSpec(message: "Replace 'enum' with 'struct'")]
            )
         ],
         macros: macros,
         fixedSource: """
         @GET<Item, APIError>("items/:id")
         public struct Fetch {
            @Path let id: Int
         }
         """,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Checks path placeholders and embedded query names", arguments: [
      ("a/:id/b/:id", "duplicatePathSegment", "Duplicate path segment ':id'"),
      ("a/:id", "missingPathParameter", "Missing @Path parameter for ':id'"),
      ("a?foo=1&foo=2", "duplicateQuery", "Duplicate query item 'foo'")
   ])
   func invalidPath(path: String, id: String, message: String) {
      assertMacroExpansion(
         """
         @GET<Item, APIError>("\(path)")
         struct Fetch {}
         """,
         expandedSource: "struct Fetch {}",
         diagnostics: [
            DiagnosticSpec(
               id: .init(domain: "WebMacros", id: id),
               message: message,
               line: 1,
               column: 22
            )
         ],
         macros: macros,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Adds @Path to a matching stored property and preserves comments and modifiers")
   func addPath() {
      let method = #"@GET<Item, APIError>("items/:id")"#
      let request = """
         struct Fetch {
            // The item to fetch.
            private let id: Int
         }
         """
      assertMacroExpansion(
         "\(method)\n\(request)",
         expandedSource: request,
         diagnostics: [
            DiagnosticSpec(
               message: "Missing @Path parameter for ':id'",
               line: 1,
               column: 22,
               fixIts: [FixItSpec(message: "Add '@Path' to 'id'")]
            )
         ],
         macros: macros,
         fixedSource: """
         \(method)
         struct Fetch {
            // The item to fetch.
            @Path private let id: Int
         }
         """,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Avoids suggesting @Path on unsuitable properties", arguments: [
      "let id: Int?", "static let id: Int = 7", "@Query let id: Int", "let id: Int, name: String"
   ])
   func noPathFix(property: String) {
      let request = """
         struct Fetch {
            \(property)
         }
         """
      assertMacroExpansion(
         "@GET<Item, APIError>(\"items/:id\")\n\(request)",
         expandedSource: request,
         diagnostics: [
            DiagnosticSpec(message: "Missing @Path parameter for ':id'", line: 1, column: 22)
         ],
         macros: macros,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Requires literal names and templates for path substitution", arguments: [
      (#""items/:id""#, "@Path(Keys.id)", "The @Path name", 3, 4),
      ("Endpoints.item", "@Path", "A path with @Path parameters", 1, 22)
   ])
   func pathLiteral(path: String, attribute: String, subject: String, line: Int, column: Int) {
      let request = """
         struct Fetch {
            \(attribute) let id: Int
         }
         """
      assertMacroExpansion(
         "@GET<Item, APIError>(\(path))\n\(request)",
         expandedSource: request,
         diagnostics: [
            DiagnosticSpec(
               id: .init(domain: "WebMacros", id: "literalRequired"),
               message: "\(subject) must be a string literal",
               line: line,
               column: column
            )
         ],
         macros: macros,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Requires two response types and a path", arguments: [
      #"@GET("items")"#,
      #"@GET<Item>("items")"#,
      #"@GET<Item, APIError, Extra>("items")"#,
      "@GET<Item, APIError>()"
   ])
   func invalidArguments(attribute: String) {
      assertMacroExpansion(
         "\(attribute)\nstruct Fetch {}",
         expandedSource: "struct Fetch {}",
         diagnostics: [
            DiagnosticSpec(
               id: .init(domain: "WebMacros", id: "invalidRequestArguments"),
               message: "Expected a success type, an error type and a path",
               line: 1,
               column: 1
            )
         ],
         macros: macros,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Offers to remove just the redundant property attribute", arguments: [
      ("Path", "id", "duplicatePathParameter", "Duplicate @Path parameter 'id'"),
      ("Query", "page", "duplicateQuery", "Duplicate query item 'page'"),
      ("Header", "accept", "duplicateHeader", "Duplicate header 'accept'"),
      ("Body", "", "duplicateBody", "A request can have at most one @Body parameter")
   ])
   func duplicateField(attribute: String, name: String, id: String, message: String) {
      let path = attribute == "Path" ? "items/:id" : "items"
      let firstName = attribute == "Header" ? "Accept" : name
      let first = name.isEmpty ? "@Body" : "@\(attribute)(\"\(firstName)\")"
      let second = name.isEmpty ? "@Body" : "@\(attribute)(\"\(name)\")"
      let request = """
         struct Fetch {
            \(first) let original: String
            \(second) let copy: String
         }
         """
      let macro = "@POST<Item, APIError>(\"\(path)\")"
      assertMacroExpansion(
         "\(macro)\n\(request)",
         expandedSource: request,
         diagnostics: [
            DiagnosticSpec(
               id: .init(domain: "WebMacros", id: id),
               message: message,
               line: 4,
               column: 4,
               fixIts: [FixItSpec(message: "Remove '@\(attribute)'")]
            )
         ],
         macros: macros,
         fixedSource: """
         \(macro)
         struct Fetch {
            \(first) let original: String
            let copy: String
         }
         """,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Checks names across the template, defaults and instance properties", arguments: [
      ("items?pa%67e=1", "Query", "page", "Duplicate query item 'page'"),
      ("items", "Header", "accept", "Duplicate header 'accept'"),
      ("items", "Path", "id", "No path segment matches @Path parameter 'id'")
   ])
   func conflictingNames(path: String, attribute: String, name: String, message: String) {
      let macro = "@GET<Item, APIError>(\"\(path)\")"
      let request = """
         @Headers(["Accept": "text/plain"])
         struct Fetch {
            @\(attribute)
            let \(name): String
         }
         """
      assertMacroExpansion(
         "\(macro)\n\(request)",
         expandedSource: request,
         diagnostics: [
            DiagnosticSpec(
               message: message,
               line: 4,
               column: 4,
               fixIts: [FixItSpec(message: "Remove '@\(attribute)'")]
            )
         ],
         macros: macros,
         fixedSource: """
         \(macro)
         @Headers(["Accept": "text/plain"])
         struct Fetch {
            let \(name): String
         }
         """,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Rejects repeated default headers")
   func duplicateHeaders() {
      assertMacroExpansion(
         """
         @GET<Item, APIError>("items")
         @Headers(["X": "a"])
         @Headers(["Y": "b"])
         struct Fetch {}
         """,
         expandedSource: """
         @Headers(["X": "a"])
         @Headers(["Y": "b"])
         struct Fetch {}
         """,
         diagnostics: [
            DiagnosticSpec(
               message: "A request can have at most one @Headers attribute",
               line: 3,
               column: 1,
               fixIts: [FixItSpec(message: "Remove '@Headers'")]
            )
         ],
         macros: macros,
         fixedSource: """
         @GET<Item, APIError>("items")
         @Headers(["X": "a"])
         struct Fetch {}
         """,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Checks case-insensitive duplicates inside a dictionary literal")
   func duplicateHeaderLiteral() {
      assertMacroExpansion(
         """
         @GET<Item, APIError>("items")
         @Headers(["X": "a", "x": "b"])
         struct Fetch {}
         """,
         expandedSource: """
         @Headers(["X": "a", "x": "b"])
         struct Fetch {}
         """,
         diagnostics: [
            DiagnosticSpec(message: "Duplicate header 'x'", line: 2, column: 21)
         ],
         macros: macros,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Explains missing converter information")
   func missingBodyType() {
      let request = """
         struct Upload {
            @Body let item = Item()
         }
         """
      assertMacroExpansion(
         "@POST<Item, APIError>(\"items\")\n\(request)",
         expandedSource: request,
         diagnostics: [
            DiagnosticSpec(
               message: "Specify the body type or provide a converter with @Body(converter)",
               line: 3,
               column: 4
            )
         ],
         macros: macros,
         indentationWidth: .spaces(3)
      )
   }

   @Test("Avoids generating an invalid extension when a peer macro already reports the error")
   func invalidHeader() {
      assertMacroExpansion(
         """
         @GET<Item, APIError>("items")
         struct Fetch {
            @Header let version: Int
         }
         """,
         expandedSource: """
         struct Fetch {
            let version: Int
         }
         """,
         diagnostics: [
            DiagnosticSpec(
               message: "@Header requires a String or String? property",
               line: 3,
               column: 25,
               fixIts: [FixItSpec(message: "Replace the type with 'String'")]
            )
         ],
         macros: ["GET": RequestMacro.self, "Header": HeaderMacro.self],
         fixedSource: """
         @GET<Item, APIError>("items")
         struct Fetch {
            @Header let version: String
         }
         """,
         indentationWidth: .spaces(3)
      )
   }
}

#endif
