import XCTest
@testable import Watchdog

final class TrackerTests: XCTestCase {
    func testRequest() throws {
        let tracker = try Tracker(endpoint: "https://example.org/insights", site: "wd_demo", userAgent: "Shop/1")
        let r = try tracker.request("SortChanged", path: "/shop", props: ["sort": "price"])
        XCTAssertEqual(r.httpMethod, "POST")
        XCTAssertNil(r.value(forHTTPHeaderField: "Watchdog-Proxy-Key"))
        let json = try JSONSerialization.jsonObject(with: XCTUnwrap(r.httpBody)) as? [String: Any]
        XCTAssertEqual(json?["site"] as? String, "wd_demo")
        let events = try XCTUnwrap(json?["events"] as? [[String: Any]])
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events.first?["name"] as? String, "SortChanged")
        XCTAssertThrowsError(try tracker.request(String(repeating: "é", count: 41), path: "/"))
        XCTAssertThrowsError(try tracker.request("pageview", path: "/?email=x"))
        XCTAssertThrowsError(try tracker.request("View", path: "/", props: ["a": String(repeating: "x", count: 2048)]))
        XCTAssertThrowsError(try Tracker(endpoint: "http://example.org", site: "wd_demo", userAgent: "Shop/1"))
    }
}
