//
//  DIDResolver.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-21.
//

import Foundation
import DIDCore
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// A structure for resolving decentralized identifiers (DIDs).
public struct DIDResolver: DIDDocumentResolverProtocol, Sendable {

    /// The resolver used for each supported AT Protocol DID method.
    private let methods: [DIDMethod: DIDDocumentResolverProtocol]

    /// A cache for decentralized identifier (DID) documents. Optional.
    public var didCache: DIDCache?

    /// Initializes a new instance of `DIDResolver`.
    ///
    /// - Parameters:
    ///   - options: A list of options for resolving decentralized identifiers (DIDs). Optional.
    ///   Defaults to `nil`.
    ///   - urlSession: The URL session instances used for requests. Defaults to `.shared`.
    public init(options: DIDResolverOptions? = nil, urlSession: URLSession = .shared) {
        self.init(
            options: options,
            networkTransport: URLSessionNetworkTransport(urlSession: urlSession)
        )
    }

    /// Initializes a new instance of `DIDResolver` with a custom network transport.
    ///
    /// - Parameters:
    ///   - options: A list of options for resolving decentralized identifiers (DIDs). Optional.
    ///   - networkTransport: The transport used to perform DID document fetches.
    internal init(options: DIDResolverOptions? = nil, networkTransport: NetworkTransport) {
        self.didCache = options?.didCache

        let plcURL = options?.plcURL?.absoluteString ?? "https://plc.directory"
        let timeout = options?.timeout ?? 3

        self.methods = [
            .plc: DIDPLCResolver(
                plcURL: plcURL,
                timeout: timeout,
                didCache: nil,
                networkTransport: networkTransport
            ),
            .web: DIDWebResolver(
                timeout: timeout,
                networkTransport: networkTransport
            )
        ]
    }

    /// Routes a DID to its supported AT Protocol method resolver.
    ///
    /// - Parameter did: The decentralized identifier (DID) to resolve.
    /// - Returns: The raw DID document JSON.
    ///
    /// - Throws: A malformed or unsupported DID error, or an error from the selected method resolver.
    public func resolveRawDIDDocument(did: String) async throws -> String {
        let parsedDID = try DID(did)
        let didMethod = parsedDID.method
        let methodName = didMethod.rawValue

        guard let method = methods[didMethod] else {
            throw ATIdentityToolsError.unsupportedDIDMethod(didMethod: methodName)
        }

        return try await method.resolveRawDIDDocument(did: did)
    }
}
