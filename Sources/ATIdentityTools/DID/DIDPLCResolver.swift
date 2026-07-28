//
//  DIDPLCResolver.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-21.
//

import Foundation
import DIDCore
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// A concrete implementation for resolving `did:plc` DID documents.
public struct DIDPLCResolver: DIDDocumentResolverProtocol, Sendable {

    /// The URL of the `did:plc`.
    public let plcURL: String

    /// The time the request can take before it times out, in seconds.
    public let timeout: Int

    /// A cache for DID documents. Optional.
    public var didCache: DIDCache?

    /// The transport used to perform HTTP requests.
    private let networkTransport: NetworkTransport

    /// Initializes a new instance of `DIDPLCResolver`.
    ///
    /// - Parameters:
    ///   - plcURL: The URL of the `did:plc`.
    ///   - timeout: The time the request can take before it times out, in seconds. Defaults to `3`.
    ///   - didCache: A cache related to decentralized identifiers (DIDs). Optional. Defaults to `nil`.
    ///   - urlSession: The URL session instances used for requests. Defaults to `.shared`.
    public init(plcURL: String, timeout: Int = 3, didCache: DIDCache? = nil, urlSession: URLSession = .shared) {
        self.init(
            plcURL: plcURL,
            timeout: timeout,
            didCache: didCache,
            networkTransport: URLSessionNetworkTransport(urlSession: urlSession)
        )
    }

    /// Initializes a new instance of `DIDPLCResolver` with a custom transport.
    ///
    /// - Parameters:
    ///   - plcURL: The URL of the `did:plc`.
    ///   - timeout: The time the request can take before it times out, in seconds.
    ///   - didCache: A cache related to decentralized identifiers (DIDs). Optional.
    ///   - networkTransport: The transport used to perform HTTP requests.
    internal init(plcURL: String, timeout: Int = 3, didCache: DIDCache? = nil, networkTransport: NetworkTransport) {
        self.plcURL = plcURL
        self.timeout = timeout
        self.didCache = didCache
        self.networkTransport = networkTransport
    }

    /// Retrieves a raw `did:plc` document from the configured PLC directory.
    ///
    /// - Parameter did: The `did:plc` value to resolve.
    /// - Returns: The raw DID document JSON.
    ///
    /// - Throws: A DID validation, timeout, URL loading, or HTTP status error.
    public func resolveRawDIDDocument(did: String) async throws -> String {
        try DIDPLCIdentifier.validate(did: did)
        guard timeout > 0 else {
            throw TimeoutError.timeout
        }

        return try await DIDUtilities.timed(seconds: UInt64(self.timeout)) {
            guard let plcHost = URL(string: plcURL),
                  let url = URL(string: "/\(did.encodedForURIComponent)", relativeTo: plcHost) else {
                throw URLError(.badURL)
            }

            var request = URLRequest(url: url)
            request.setValue("application/did+ld+json,application/json", forHTTPHeaderField: "Accept")
            request.httpMethod = "GET"

            let (httpResponse, data) = try await networkTransport.response(for: request)

            switch httpResponse.statusCode {
                case 200:
                    guard let responseString = String(data: data, encoding: .utf8) else {
                        throw URLError(.badServerResponse)
                    }

                    return responseString
                case 404:
                    throw ATIdentityToolsError.didNotFound(did: did)
                default:
                    throw DIDResolverError.requestFailed(
                        resolver: "DIDPLCResolver",
                        code: httpResponse.statusCode,
                        message: HTTPURLResponse.localizedString(forStatusCode: httpResponse.statusCode)
                    )
            }
        }
    }
}
