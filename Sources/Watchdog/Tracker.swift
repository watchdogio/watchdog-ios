import Foundation

private final class NoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

public struct Tracker: Sendable {
    public enum Failure: Error { case configuration, event, response }
    private let endpoint: URL
    private let site: String
    private let userAgent: String
    private static let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.httpCookieStorage = nil
        config.urlCredentialStorage = nil
        config.timeoutIntervalForResource = 10
        return URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
    }()

    public init(endpoint: String, site: String, userAgent: String) throws {
        guard let url = URL(string: endpoint), url.scheme == "https",
              let host = url.host, !host.isEmpty, url.user == nil, url.password == nil,
              url.query == nil, url.fragment == nil, !site.isEmpty, !userAgent.isEmpty,
              userAgent.rangeOfCharacter(from: .controlCharacters) == nil else {
            throw Failure.configuration
        }
        self.endpoint = url
        self.site = site
        self.userAgent = userAgent
    }

    private struct Event: Encodable {
        let name: String
        let path: String
        let props: [String: String]
    }
    private struct Batch: Encodable {
        let site: String
        let events: [Event]
    }

    func request(_ name: String, path: String, props: [String: String] = [:]) throws -> URLRequest {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              name.rangeOfCharacter(from: .controlCharacters) == nil, name.utf8.count <= 80,
              path.hasPrefix("/"), path.utf8.count <= 1024,
              path.rangeOfCharacter(from: .controlCharacters) == nil,
              !path.contains("?"), !path.contains("#"),
              try encoder.encode(props).count <= 2048 else { throw Failure.event }
        let event = Event(name: name, path: path, props: props)
        let body = try encoder.encode(Batch(site: site, events: [event]))
        guard body.count <= 32768 else { throw Failure.event }
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.httpBody = body
        request.setValue("text/plain;charset=UTF-8", forHTTPHeaderField: "Content-Type")
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        return request
    }

    public func send(_ name: String, path: String, props: [String: String] = [:]) async throws -> Int {
        let request = try request(name, path: path, props: props)
        let (_, response) = try await Self.session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw Failure.response }
        return http.statusCode
    }
}
