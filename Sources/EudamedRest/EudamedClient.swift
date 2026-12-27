// Generated client types and operations are produced at build time by the
// swift-openapi-generator plugin from openapi.yaml.

import Foundation
import OpenAPIRuntime
import OpenAPIURLSession
import Logging

private let logger = Logger(label: "EudamedClient.pagination")

/// The EUDAMED server a ``Client`` connects to.
public enum EudamedServer: Sendable, Hashable {
    /// Local EUDAMED services at `http://127.0.0.1:8080`.
    case local
    /// The EUDAMED public Datalake API at
    /// `https://api.datalake.sante.service.ec.europa.eu/eudamed`.
    case production
    /// Any other base URL, e.g. `http://localhost:9090`.
    case custom(URL)

    /// The server used when none is specified.
    public static let `default`: EudamedServer = .local

    /// The base URL that the operation paths (`/actors`, `/reference`, `/udi`) are appended to.
    public func url() throws -> URL {
        switch self {
        case .local: return try Servers.Server2.url()
        case .production: return try Servers.Server1.url()
        case .custom(let url): return url
        }
    }
}

extension Client {
    /// Creates a client for the EUDAMED public API.
    ///
    /// - Parameter server: The server to connect to. Defaults to ``EudamedServer/default`` (local services).
    public init(server: EudamedServer = .default) throws {
        self.init(
            serverURL: try server.url(),
            transport: URLSessionTransport()
        )
    }

    /// Creates a client for the EUDAMED public API at the given base URL.
    public init(baseURL: URL) {
        self.init(serverURL: baseURL, transport: URLSessionTransport())
    }
}
