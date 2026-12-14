# ``WebStub``

Test how your app handles HTTP responses using local files.

## Overview

Use ``StubbedWebClient`` anywhere your app accepts a `WebClient`. Each request type has its own
``StubChain``. Register a response file to test a single outcome, or queue several files to
simulate a failure followed by a successful retry.

The client runs the request's usual validation and conversion logic. You can also simulate
a delay or forward selected requests to another client.

## Topics

### Stubbing Requests

- <doc:GettingStarted>
- <doc:TakeMoreControl>
- ``StubbedWebClient``
- ``StubbedWebClient/Configuration``
- ``StubChain``

### Simulating Latency

- <doc:CustomizeLatency>
- ``Latency``
- ``ExactLatency``
- ``RandomLatency``

### Handling Errors

- ``StubbedWebClientError``
- ``StubChainError``
- ``FilenameRequestExecutionError``
- ``ResponseParserError``
