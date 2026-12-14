# ``WebStub``

Simulate HTTP responses and network errors in tests and previews.

## Overview

Use ``StubbedWebClient`` wherever your app accepts a `WebClient`. Register responses in a
``StubChain`` using Swift values, files, or closures. Each HTTP response goes through the
request's usual validator and converters.

Start with <doc:GettingStarted> to test a single call. You can also choose a response based
on a request's parameters, check which calls your app made, or simulate a timeout followed
by a successful retry. Forward selected calls to another client when you need a live service.

## Update Existing Tests

- Use `var` when configuring a `StubbedWebClient.Configuration` after initialization.
  The client now stores a copy of the configuration.
- Catch ``ResponseFileError`` for malformed files. Its `reason` is the ``ResponseParserError``
  you previously caught directly. Use `url` and `line` to locate the problem.
- If a test expects a trailing newline in a file response, include it in the file. The parser
  now preserves the body exactly as stored.

## Topics

### Stubbing Requests

- <doc:GettingStarted>
- <doc:MatchingRequests>
- <doc:TakeMoreControl>
- ``StubbedWebClient``
- ``StubbedWebClient/Configuration``
- ``StubResponse``
- ``StubChain``
- ``ExhaustionPolicy``

### Simulating Latency

- <doc:CustomizeLatency>
- ``Latency``
- ``ExactLatency``
- ``RandomLatency``

### Handling Errors

- ``WebStubError``
- ``StubbedWebClientError``
- ``StubChainError``
- ``FilenameRequestExecutionError``
- ``ResponseFileError``
- ``ResponseParserError``
