# Install Network

Add the package with Swift Package Manager and choose the libraries your target needs.

The current branch requires Swift 6.3 or later. The minimum deployment targets are iOS 15,
macOS 12, Mac Catalyst 15, tvOS 15, watchOS 8, and visionOS 1.

## Choose the Products

- Add `Web` wherever you declare requests or use the `WebClient` protocol.
- Add `WebCore` to targets that send requests through `URLSession`.
- Add `WebStub` to targets that simulate responses, such as tests and previews.

Swift Package Manager builds the macro plug-in and its dependencies automatically.

## Add the Package in Xcode

1. Choose **File → Add Package Dependencies…**.
2. Enter `https://github.com/InstrumentBox/Network`.
3. Choose a dependency rule, then click **Add Package**. Select the `main` branch to use
   the macro and stubbing features described in these guides.
4. Assign each library to the targets that use it and click **Add Package**.

If you already have a local checkout or a Git submodule, choose **Add Local…** and select
the directory that contains `Package.swift`. Adding the entire package lets Xcode build the
compiler plug-in alongside the libraries.

## Add the Package to a Swift Manifest

This example defines a library that sends requests and a test target that uses stubs.
Adapt the target names and platforms to your project.

```swift
// swift-tools-version:6.3
import PackageDescription

let package = Package(
   name: "ArticleService",
   platforms: [
      .iOS(.v15),
      .macOS(.v12)
   ],
   dependencies: [
      .package(url: "https://github.com/InstrumentBox/Network", branch: "main")
   ],
   targets: [
      .target(
         name: "ArticleService",
         dependencies: [
            .product(name: "Web", package: "Network"),
            .product(name: "WebCore", package: "Network")
         ]
      ),
      .testTarget(
         name: "ArticleServiceTests",
         dependencies: [
            "ArticleService",
            .product(name: "Web", package: "Network"),
            .product(name: "WebStub", package: "Network")
         ]
      )
   ]
)
```

The manifest follows `main` so the examples match the current source. For a released version,
replace `branch: "main"` with a version requirement such as `from: "5.1.0"`. The `5.1.0` tag
predates the latest macro diagnostics, path encoding changes, and inline responses in
`WebStub`. Check the documentation for the version you select.

Once you can `import Web` and `import WebCore`, follow <doc:FirstRequest>.
