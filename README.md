# Watchdog for iOS and Swift

Send a screen view or a custom action to your [Watchdog](https://watchdog.io) site. Each call submits one event and returns the HTTP status. Run the example only after consent and replace the sample values with your public site ID and your own HTTPS endpoint.

## Set up

Add this checkout as a local package in Xcode and link the Watchdog product. Requires iOS 15+ or macOS 12+ and Swift 5.9+.

Configure [POST /insights](https://watchdog.io/docs/first-party#wire-contract-for-any-server) on your server. Keep the proxy key there. Use a fixed URL from trusted configuration. A native client typically sends no Origin header. For strict websites use a separate app site with relaxed origins. Never invent an Origin.

## Record an event

```swift
import Watchdog

let tracker = try Tracker(endpoint: "https://example.org/insights",
                          site: "wd_YOUR_SITE_ID", userAgent: "Store/1 (iPhone; Mobile)")
let status = try await tracker.send("pageview", path: "/ios/catalog")
let action = try await tracker.send("SortChanged", path: "/ios/catalog",
                                    props: ["sort": "price"])
```

Use a short app and device-family user agent without device identifiers. In SwiftUI call from a Task when the selected route changes. Catch transport errors without logging the request.

Use `pageview` once per visible screen change. An action like `SortChanged` counts separately and does not extend the five-minute online window. Use stable paths without queries, fragments, user IDs or search terms. Keep labels and properties free of personal data. Watchdog stores them in your archive.

## Check delivery

| Result | Meaning |
| --- | --- |
| 202 | Accepted. Look for the path or action in Real-time. |
| 204 | Discarded. Do not retry. |
| 400 or 413 | Check JSON, UTF-8 byte limits and field names. |
| 403 or 404 | Check site, route, server key and origin settings. |
| Other status or network failure | Delivery is unconfirmed. Avoid automatic retries to prevent duplicates. |

The [collection guide](https://watchdog.io/docs/native-apps) covers the wire format. These calls represent the device sending them. A backend sending requests on behalf of visitors must follow the [proxy rules](https://watchdog.io/docs/first-party) to preserve visitor attribution.

## Test locally

Run `swift test` on macOS. Tests only build requests.
