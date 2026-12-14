# Log Requests and Responses

Inspect the HTTP method, URL, headers, and body size of requests and responses in the
Xcode console.

## Enable Logging

In Xcode, choose **Product → Scheme → Edit Scheme…**. Select **Run → Arguments**, then add
`NETWORK_LOGGING` under **Environment Variables**. Choose one of these values and relaunch
the app.

| Value     | Request output                                    | Response output            |
|-----------|---------------------------------------------------|----------------------------|
| `ON`      | Method, URL, headers, and body size               | Status, headers, body size |
| `ON CURL` | A curl command that includes the request body     | Status, headers, body size |

Size summaries appear only for nonempty bodies. The curl command includes the bytes of a
nonempty request body. The response log never includes the body itself.

The clients read the process environment when they first create a logger. To turn logging
off, remove or disable the variable and relaunch. You can also set the same variable when
launching a process outside Xcode.

> Important: URLs, headers, and request bodies can contain credentials and personal data.
> Review the output before sharing it. Check quoting and remove sensitive values before
> running a logged curl command.

## Filter the Output

Both `URLSessionWebClient` and `StubbedWebClient` write trace messages to the
`InstrumentBox.Network.WebCore` subsystem. Filter by `Request`, `Request cURL`, or `Response`
to see one category. The request type in each message helps you match a response to the
code that sent the request.
