//
//  RequestPath.swift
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

import Foundation
import SwiftSyntax

/// Only complete segments before the query and fragment can contain placeholders.
struct RequestPath {
   enum Part {
      case text(String)
      case parameter(TokenSyntax)
   }

   let expression: ExprSyntax
   private(set) var parts: [Part] = []
   private(set) var queryNames: Set<String> = []

   init(
      expression: ExprSyntax,
      parameters: [RequestParameter],
      instanceProperties: [String: VariableDeclSyntax]
   ) throws {
      self.expression = expression
      guard let literal = expression.stringValue else {
         if !parameters.isEmpty {
            throw MacroIssue.literalRequired("A path with @Path parameters").error(at: expression)
         }
         return
      }

      let path = literal.prefix { $0 != "?" && $0 != "#" }
      let placeholders = path.split(separator: "/").filter { $0.hasPrefix(":") && $0.count > 1 }
      var names: Set<String> = []
      for placeholder in placeholders {
         let name = String(placeholder.dropFirst())
         guard names.insert(name).inserted else {
            throw MacroIssue.duplicatePathSegment(name).error(at: expression)
         }
      }

      var properties: [String: TokenSyntax] = [:]
      for parameter in parameters {
         guard let name = parameter.key.stringValue else {
            throw MacroIssue.literalRequired("The @Path name").error(at: parameter.attribute)
         }
         guard properties[name] == nil else {
            throw MacroIssue.duplicatePathParameter(name).error(at: parameter.attribute)
         }
         guard names.contains(name) else {
            throw MacroIssue.unusedPathParameter(name).error(at: parameter.attribute)
         }
         properties[name] = parameter.property
      }

      var start = literal.startIndex
      for placeholder in placeholders {
         let name = String(placeholder.dropFirst())
         guard let property = properties[name] else {
            let fix = instanceProperties[name].flatMap(MacroFix.addPath)
            throw MacroIssue.missingPathParameter(name).error(at: expression, fixIt: fix)
         }

         if start < placeholder.startIndex {
            parts.append(.text(String(literal[start..<placeholder.startIndex])))
         }
         parts.append(.parameter(property))
         start = placeholder.endIndex
      }

      if !parts.isEmpty, start < literal.endIndex {
         parts.append(.text(String(literal[start...])))
      }
      let suffix = literal[path.endIndex...]
      if suffix.first == "?" {
         let query = suffix.dropFirst().prefix { $0 != "#" }
         for item in query.split(separator: "&") {
            let key = String(item.prefix { $0 != "=" })
            let name = key.removingPercentEncoding ?? key
            guard queryNames.insert(name).inserted else {
               throw MacroIssue.duplicateQuery(name).error(at: expression)
            }
         }
      }
   }
}
