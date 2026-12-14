//
//  WebMacros.swift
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

/// A duplicate parameter name detected while building a request.
///
/// The macro checks literal names at compile time. If a name depends on an expression,
/// the generated `toURLRequest(with:)` method checks it before sending the request.
public enum RequestParameterError: Error, Equatable {
   /// The query already contains an item with the given name.
   case duplicateQueryItem(String)

   /// A header with the same name already exists. The comparison ignores case.
   case duplicateHeader(String)
}

/// Generates a ``Request`` conformance that uses the HTTP `CONNECT` method.
///
/// Apply this macro to a struct or class. See <doc:MacrosRequestDeclaration> for examples.
///
/// - Parameters:
///   - SuccessObject: The `Sendable` type the client returns on success.
///   - ErrorObject: The `Error` type the client throws for an API error.
///   - path: A relative path or absolute URL. Use a string literal with placeholders
///           such as `articles/:id` when you supply values with `@Path`.
@attached(
   extension,
   conformances: Request,
   names:
      named(SuccessObject),
      named(ErrorObject),
      named(successObjectResponseConverter),
      named(errorObjectResponseConverter),
      named(toURLRequest(with:))
)
public macro CONNECT<SuccessObject, ErrorObject>(_ path: String) = #externalMacro(
   module: "WebMacros",
   type: "RequestMacro"
)

/// Generates a ``Request`` conformance that uses the HTTP `DELETE` method.
///
/// Apply this macro to a struct or class. See <doc:MacrosRequestDeclaration> for examples.
///
/// - Parameters:
///   - SuccessObject: The `Sendable` type the client returns on success.
///   - ErrorObject: The `Error` type the client throws for an API error.
///   - path: A relative path or absolute URL. Use a string literal with placeholders
///           such as `articles/:id` when you supply values with `@Path`.
@attached(
   extension,
   conformances: Request,
   names:
      named(SuccessObject),
      named(ErrorObject),
      named(successObjectResponseConverter),
      named(errorObjectResponseConverter),
      named(toURLRequest(with:))
)
public macro DELETE<SuccessObject, ErrorObject>(_ path: String) = #externalMacro(
   module: "WebMacros",
   type: "RequestMacro"
)

/// Generates a ``Request`` conformance that uses the HTTP `GET` method.
///
/// Apply this macro to a struct or class. See <doc:MacrosRequestDeclaration> for examples.
///
/// - Parameters:
///   - SuccessObject: The `Sendable` type the client returns on success.
///   - ErrorObject: The `Error` type the client throws for an API error.
///   - path: A relative path or absolute URL. Use a string literal with placeholders
///           such as `articles/:id` when you supply values with `@Path`.
@attached(
   extension,
   conformances: Request,
   names:
      named(SuccessObject),
      named(ErrorObject),
      named(successObjectResponseConverter),
      named(errorObjectResponseConverter),
      named(toURLRequest(with:))
)
public macro GET<SuccessObject, ErrorObject>(_ path: String) = #externalMacro(
   module: "WebMacros",
   type: "RequestMacro"
)

/// Generates a ``Request`` conformance that uses the HTTP `HEAD` method.
///
/// Apply this macro to a struct or class. See <doc:MacrosRequestDeclaration> for examples.
///
/// - Parameters:
///   - SuccessObject: The `Sendable` type the client returns on success.
///   - ErrorObject: The `Error` type the client throws for an API error.
///   - path: A relative path or absolute URL. Use a string literal with placeholders
///           such as `articles/:id` when you supply values with `@Path`.
@attached(
   extension,
   conformances: Request,
   names:
      named(SuccessObject),
      named(ErrorObject),
      named(successObjectResponseConverter),
      named(errorObjectResponseConverter),
      named(toURLRequest(with:))
)
public macro HEAD<SuccessObject, ErrorObject>(_ path: String) = #externalMacro(
   module: "WebMacros",
   type: "RequestMacro"
)

/// Generates a ``Request`` conformance that uses the HTTP `OPTIONS` method.
///
/// Apply this macro to a struct or class. See <doc:MacrosRequestDeclaration> for examples.
///
/// - Parameters:
///   - SuccessObject: The `Sendable` type the client returns on success.
///   - ErrorObject: The `Error` type the client throws for an API error.
///   - path: A relative path or absolute URL. Use a string literal with placeholders
///           such as `articles/:id` when you supply values with `@Path`.
@attached(
   extension,
   conformances: Request,
   names:
      named(SuccessObject),
      named(ErrorObject),
      named(successObjectResponseConverter),
      named(errorObjectResponseConverter),
      named(toURLRequest(with:))
)
public macro OPTIONS<SuccessObject, ErrorObject>(_ path: String) = #externalMacro(
   module: "WebMacros",
   type: "RequestMacro"
)

/// Generates a ``Request`` conformance that uses the HTTP `PATCH` method.
///
/// Apply this macro to a struct or class. See <doc:MacrosRequestDeclaration> for examples.
///
/// - Parameters:
///   - SuccessObject: The `Sendable` type the client returns on success.
///   - ErrorObject: The `Error` type the client throws for an API error.
///   - path: A relative path or absolute URL. Use a string literal with placeholders
///           such as `articles/:id` when you supply values with `@Path`.
@attached(
   extension,
   conformances: Request,
   names:
      named(SuccessObject),
      named(ErrorObject),
      named(successObjectResponseConverter),
      named(errorObjectResponseConverter),
      named(toURLRequest(with:))
)
public macro PATCH<SuccessObject, ErrorObject>(_ path: String) = #externalMacro(
   module: "WebMacros",
   type: "RequestMacro"
)

/// Generates a ``Request`` conformance that uses the HTTP `POST` method.
///
/// Apply this macro to a struct or class. See <doc:MacrosRequestDeclaration> for examples.
///
/// - Parameters:
///   - SuccessObject: The `Sendable` type the client returns on success.
///   - ErrorObject: The `Error` type the client throws for an API error.
///   - path: A relative path or absolute URL. Use a string literal with placeholders
///           such as `articles/:id` when you supply values with `@Path`.
@attached(
   extension,
   conformances: Request,
   names:
      named(SuccessObject),
      named(ErrorObject),
      named(successObjectResponseConverter),
      named(errorObjectResponseConverter),
      named(toURLRequest(with:))
)
public macro POST<SuccessObject, ErrorObject>(_ path: String) = #externalMacro(
   module: "WebMacros",
   type: "RequestMacro"
)

/// Generates a ``Request`` conformance that uses the HTTP `PUT` method.
///
/// Apply this macro to a struct or class. See <doc:MacrosRequestDeclaration> for examples.
///
/// - Parameters:
///   - SuccessObject: The `Sendable` type the client returns on success.
///   - ErrorObject: The `Error` type the client throws for an API error.
///   - path: A relative path or absolute URL. Use a string literal with placeholders
///           such as `articles/:id` when you supply values with `@Path`.
@attached(
   extension,
   conformances: Request,
   names:
      named(SuccessObject),
      named(ErrorObject),
      named(successObjectResponseConverter),
      named(errorObjectResponseConverter),
      named(toURLRequest(with:))
)
public macro PUT<SuccessObject, ErrorObject>(_ path: String) = #externalMacro(
   module: "WebMacros",
   type: "RequestMacro"
)

/// Generates a ``Request`` conformance that uses the HTTP `TRACE` method.
///
/// Apply this macro to a struct or class. See <doc:MacrosRequestDeclaration> for examples.
///
/// - Parameters:
///   - SuccessObject: The `Sendable` type the client returns on success.
///   - ErrorObject: The `Error` type the client throws for an API error.
///   - path: A relative path or absolute URL. Use a string literal with placeholders
///           such as `articles/:id` when you supply values with `@Path`.
@attached(
   extension,
   conformances: Request,
   names:
      named(SuccessObject),
      named(ErrorObject),
      named(successObjectResponseConverter),
      named(errorObjectResponseConverter),
      named(toURLRequest(with:))
)
public macro TRACE<SuccessObject, ErrorObject>(_ path: String) = #externalMacro(
   module: "WebMacros",
   type: "RequestMacro"
)

// MARK: -

/// Substitutes a non-optional instance property for the path segment with the same name.
///
/// Pass the original value without percent encoding. The macro encodes it as one segment.
@attached(peer)
public macro Path() = #externalMacro(module: "WebMacros", type: "PathMacro")

/// Substitutes a non-optional instance property for a named path segment.
///
/// Pass the original value. The macro percent-encodes it as one segment.
///
/// - Parameters:
///   - segmentName: A string literal matching the placeholder without its leading colon.
@attached(peer)
public macro Path(_ segmentName: String) = #externalMacro(module: "WebMacros", type: "PathMacro")

/// Adds a query item named after the instance property. A `nil` value omits the item.
@attached(peer)
public macro Query() = #externalMacro(module: "WebMacros", type: "QueryMacro")

/// Adds a named query item unless the property's value is `nil`.
///
/// - Parameters:
///   - queryItemName: A name that is unique across the path and the query properties.
@attached(peer)
public macro Query(_ queryItemName: String) = #externalMacro(
   module: "WebMacros",
   type: "QueryMacro"
)

/// Adds a header named after a stored `String` or `String?` instance property.
///
/// A `nil` value omits the header. Use `@Headers` for constant values.
@attached(peer)
public macro Header() = #externalMacro(module: "WebMacros", type: "HeaderMacro")

/// Adds a named header using a stored `String` or `String?` instance property.
///
/// Omit the initializer and accessors. A `nil` value omits the header.
///
/// - Parameters:
///   - headerName: The name of the header. Header names must be unique regardless of case.
@attached(peer)
public macro Header(_ headerName: String) = #externalMacro(module: "WebMacros", type: "HeaderMacro")

/// Adds headers shared by all instances of a request.
///
/// Apply this macro once to a request struct or class. Use ``Header(_:)`` for values
/// that vary between instances.
///
/// - Parameters:
///   - headers: A dictionary of HTTP header names and values.
@attached(peer)
public macro Headers(_ headers: [String: String]) = #externalMacro(
   module: "WebMacros",
   type: "HeadersMacro"
)

/// Uses an instance property as the request body.
///
/// Mark at most one property and declare its type explicitly. The macro unwraps optional
/// values and uses ``StringBodyConverter`` for `String` or ``JSONEncoderBodyConverter`` for
/// other `Encodable` types. For `nil`, it omits the body and adds no `Content-Type` header.
/// A `Content-Type` set with `@Header` or `@Headers` takes precedence over the converter's value.
@attached(peer)
public macro Body() = #externalMacro(module: "WebMacros", type: "BodyMacro")

/// Uses a custom converter to encode an instance property as the request body.
///
/// Declare an optional body as `T?` or `Optional<T>`. If the value is `nil`, the macro
/// skips the converter and sends the request without a body, preserving any headers you set.
/// For a non-nil value, the converter supplies `Content-Type` unless you set it yourself.
///
/// - Parameters:
///   - converter: A converter that accepts the property's value. For `T?`, it receives a `T`.
@attached(peer)
public macro Body(_ converter: (any BodyConverter)) = #externalMacro(
   module: "WebMacros",
   type: "BodyMacro"
)

/// Marks a request as exempt from the default authorization check in `WebCore`.
///
/// The macro adds conformance to ``NonAuthorizableRequest``. A custom authorizer can
/// override the default check.
@attached(extension, conformances: NonAuthorizableRequest)
public macro SkippedAuthorization() = #externalMacro(
   module: "WebMacros",
   type: "SkippedAuthorizationMacro"
)
