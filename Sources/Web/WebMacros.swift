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

/// An error thrown when request parameter names can only be checked at runtime.
public enum RequestParameterError: Error, Equatable {
   /// The query already contains an item with the given name.
   case duplicateQueryItem(String)

   /// The request already contains a header with the given case-insensitive name.
   case duplicateHeader(String)
}

/// Generates conformance to a ``Request`` protocol and uses *CONNECT* HTTP method.
///
/// - Parameters:
///   - SuccessObject: A type of object which will be returned if network call will succeed with
///                    successful status code.
///   - ErrorObject: A type of error object which will be thrown if network call will succeed with
///                  unsuccessful status code. Type of `ErrorObject` MUST conform to `Error`.
///   - path: A path string that is used to construct URL.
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

/// Generates conformance to a ``Request`` protocol and uses *DELETE* HTTP method.
///
/// - Parameters:
///   - SuccessObject: A type of object which will be returned if network call will succeed with
///                    successful status code.
///   - ErrorObject: A type of error object which will be thrown if network call will succeed with
///                  unsuccessful status code. Type of `ErrorObject` MUST conform to `Error`.
///   - path: A path string that is used to construct URL. It may have variables that begin with
///           colon, e.g. `path/:to/resource`.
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

/// Generates conformance to a ``Request`` protocol and uses *GET* HTTP method.
///
/// - Parameters:
///   - SuccessObject: A type of object which will be returned if network call will succeed with
///                    successful status code.
///   - ErrorObject: A type of error object which will be thrown if network call will succeed with
///                  unsuccessful status code. Type of `ErrorObject` MUST conform to `Error`.
///   - path: A path string that is used to construct URL. It may have variables that begin with
///           colon, e.g. `path/:to/resource`.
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

/// Generates conformance to a ``Request`` protocol and uses *HEAD* HTTP method.
///
/// - Parameters:
///   - SuccessObject: A type of object which will be returned if network call will succeed with
///                    successful status code.
///   - ErrorObject: A type of error object which will be thrown if network call will succeed with
///                  unsuccessful status code. Type of `ErrorObject` MUST conform to `Error`.
///   - path: A path string that is used to construct URL. It may have variables that begin with
///           colon, e.g. `path/:to/resource`.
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

/// Generates conformance to a ``Request`` protocol and uses *OPTIONS* HTTP method.
///
/// - Parameters:
///   - SuccessObject: A type of object which will be returned if network call will succeed with
///                    successful status code.
///   - ErrorObject: A type of error object which will be thrown if network call will succeed with
///                  unsuccessful status code. Type of `ErrorObject` MUST conform to `Error`.
///   - path: A path string that is used to construct URL. It may have variables that begin with
///           colon, e.g. `path/:to/resource`.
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

/// Generates conformance to a ``Request`` protocol and uses *PATCH* HTTP method.
///
/// - Parameters:
///   - SuccessObject: A type of object which will be returned if network call will succeed with
///                    successful status code.
///   - ErrorObject: A type of error object which will be thrown if network call will succeed with
///                  unsuccessful status code. Type of `ErrorObject` MUST conform to `Error`.
///   - path: A path string that is used to construct URL. It may have variables that begin with
///           colon, e.g. `path/:to/resource`.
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

/// Generates conformance to a ``Request`` protocol and uses *POST* HTTP method.
///
/// - Parameters:
///   - SuccessObject: A type of object which will be returned if network call will succeed with
///                    successful status code.
///   - ErrorObject: A type of error object which will be thrown if network call will succeed with
///                  unsuccessful status code. Type of `ErrorObject` MUST conform to `Error`.
///   - path: A path string that is used to construct URL. It may have variables that begin with
///           colon, e.g. `path/:to/resource`.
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

/// Generates conformance to a ``Request`` protocol and uses *PUT* HTTP method.
///
/// - Parameters:
///   - SuccessObject: A type of object which will be returned if network call will succeed with
///                    successful status code.
///   - ErrorObject: A type of error object which will be thrown if network call will succeed with
///                  unsuccessful status code. Type of `ErrorObject` MUST conform to `Error`.
///   - path: A path string that is used to construct URL. It may have variables that begin with
///           colon, e.g. `path/:to/resource`.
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

/// Generates conformance to a ``Request`` protocol and uses *TRACE* HTTP method.
///
/// - Parameters:
///   - SuccessObject: A type of object which will be returned if network call will succeed with
///                    successful status code.
///   - ErrorObject: A type of error object which will be thrown if network call will succeed with
///                  unsuccessful status code. Type of `ErrorObject` MUST conform to `Error`.
///   - path: A path string that is used to construct URL. It may have variables that begin with
///           colon, e.g. `path/:to/resource`.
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
/// - Parameters:
///   - segmentName: A string literal matching the placeholder without its leading colon.
@attached(peer)
public macro Path(_ segmentName: String) = #externalMacro(module: "WebMacros", type: "PathMacro")

/// Adds a query item named after the instance property. A `nil` value omits the item.
@attached(peer)
public macro Query() = #externalMacro(module: "WebMacros", type: "QueryMacro")

/// Adds a named query item using the value of an instance property.
///
/// - Parameters:
///   - queryItemName: The name of the query item. It must be unique across the path and
///                    the query properties.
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
/// - Parameters:
///   - headerName: The name of the header. Header names must be unique regardless of case.
@attached(peer)
public macro Header(_ headerName: String) = #externalMacro(module: "WebMacros", type: "HeaderMacro")

/// Defines headers on a request class or structure.
///
/// - Parameters:
///   - headers: Headers to include in every instance of the request.
@attached(peer)
public macro Headers(_ headers: [String: String]) = #externalMacro(
   module: "WebMacros",
   type: "HeadersMacro"
)

/// Uses a non-optional instance property as the request body.
///
/// Mark at most one property. The macro selects ``StringBodyConverter`` for `String` and
/// ``JSONEncoderBodyConverter`` for other `Encodable` types.
@attached(peer)
public macro Body() = #externalMacro(module: "WebMacros", type: "BodyMacro")

/// Uses a custom converter to encode a non-optional instance property as the request body.
///
/// - Parameters:
///   - converter: A body converter whose input type matches the property.
@attached(peer)
public macro Body(_ converter: (any BodyConverter)) = #externalMacro(
   module: "WebMacros",
   type: "BodyMacro"
)

/// Generates conformance of the request to ``NonAuthorizableRequest``.
@attached(extension, conformances: NonAuthorizableRequest)
public macro SkippedAuthorization() = #externalMacro(
   module: "WebMacros",
   type: "SkippedAuthorizationMacro"
)
