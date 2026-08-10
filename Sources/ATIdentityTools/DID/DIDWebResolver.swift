//
//  DIDWebResolver.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-21.
//

import Foundation
import DIDCore
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// A concrete implementation for resolving `did:web` DID documents.
public struct DIDWebResolver: DIDDocumentResolverProtocol, Sendable {

    /// The time the request can take before it times out, in seconds.
    public let timeout: Int

    /// A cache for decentralized identifier (DID) documents. Optional.
    public var didCache: DIDCache?

    /// The transport used to perform HTTP requests.
    private let networkTransport: NetworkTransport

    /// The URL slug to find the DID Document.
    private let docPath: String = "/.well-known/did.json"

    /// Initializes a new instance of `DIDWebResolver`.
    ///
    /// - Parameters:
    ///   - timeout: The time the request can take before it times out, in seconds. Defaults to `3`.
    ///   - didCache: A cache related to decentralized identifiers (DIDs). Optional. Defaults to `nil`.
    ///   - urlSession: The URL session instances used for requests. Defaults to `.shared`.
    public init(timeout: Int = 3, didCache: DIDCache? = nil, urlSession: URLSession = .shared) {
        self.init(
            timeout: timeout,
            didCache: didCache,
            networkTransport: URLSessionNetworkTransport(urlSession: urlSession)
        )
    }

    /// Initializes a new instance of `DIDWebResolver` with a custom transport.
    ///
    /// - Parameters:
    ///   - timeout: The time the request can take before it times out, in seconds.
    ///   - didCache: A cache related to decentralized identifiers (DIDs). Optional.
    ///   - networkTransport: The transport used to perform HTTP requests.
    internal init(timeout: Int, didCache: DIDCache? = nil, networkTransport: NetworkTransport) {
        self.timeout = timeout
        self.didCache = didCache
        self.networkTransport = networkTransport
    }

    /// Retrieves a raw AT Protocol-compatible `did:web` document.
    ///
    /// - Parameter did: The `did:web` value to resolve.
    /// - Returns: The raw DID document JSON.
    ///
    /// - Throws: A DID validation, AT Protocol policy, timeout, URL loading, or HTTP status error.
    public func resolveRawDIDDocument(did: String) async throws -> String {
        let identifier = try DIDWebIdentifier(did)

        if did.split(separator: ":", omittingEmptySubsequences: false).count > 3 {
            throw ATIdentityToolsError.unsupportedDIDWebPath(did: did)
        }

        guard DIDWebIdentifier.isValidForATProtocol(did) else {
            throw ATIdentityToolsError.unsupportedDIDWebPort(did: did)
        }

        let baseURL = try DIDWebIdentifier.convertDIDWebToURL(identifier: identifier.identifier)
        guard var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false) else {
            throw URLError(.badURL)
        }
        components.path = self.docPath

        guard let finalURL = components.url, timeout > 0 else {
            throw TimeoutError.timeout
        }

        return try await DIDUtilities.timed(seconds: UInt64(self.timeout)) {
            var request = URLRequest(url: finalURL)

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
                        resolver: "DIDWebResolver",
                        code: httpResponse.statusCode,
                        message: HTTPURLResponse.localizedString(forStatusCode: httpResponse.statusCode)
                    )
            }
        }
    }
}
