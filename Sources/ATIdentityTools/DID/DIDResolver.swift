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
public struct DIDResolver: DIDDocumentResolverProtocol {

    /// A dictionary of `did` method resolvers.
    public let methods: [String: DIDDocumentResolverProtocol]

    /// A cache related to decentralized identifiers (DIDs). Optional.
    public var didCache: DIDCache?

    /// The transport used to perform HTTP requests.
    private let networkTransport: NetworkTransport

    /// Initializes a new instance of `DIDResolver`.
    ///
    /// - Parameters:
    ///   - options: A llist of options for resolving decentralized identifiers (DIDs). Optional.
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
        self.networkTransport = networkTransport

        let plcURL = options?.plcURL?.absoluteString ?? "https://plc.directory"
        let timeout = options?.timeout ?? 3

        self.methods = [
            "plc": DIDPLCResolver(
                plcURL: plcURL,
                timeout: timeout,
                didCache: options?.didCache,
                networkTransport: networkTransport
            ),
            "web": DIDWebResolver(
                timeout: timeout,
                networkTransport: networkTransport
            )
        ]
    }

    public func resolveRawDIDDocument(did: String) async throws -> String {
        let splitdDID = did.split(separator: ":")
        guard splitdDID.count >= 3, splitdDID[0] == "did" else {
            throw ATIdentityToolsError.poorlyFormattedDID(did: did)
        }

        let method = self.methods.first { $0.key == String(splitdDID[1])}

        guard let method = method else {
            throw ATIdentityToolsError.unsupportedDIDMethod(didMethod: String(splitdDID[1]))
        }

        return try await method.value.resolveRawDIDDocument(did: did)
    }
}
