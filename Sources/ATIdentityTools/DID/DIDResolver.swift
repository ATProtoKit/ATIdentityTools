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

/// Resolves AT Protocol decentralized identifiers (DIDs) to DID documents.
///
/// The resolver parses each DID and delegates `did:plc` values to a PLC directory
/// resolver and `did:web` values to a web resolver. The operations inherited from
/// ``DIDDocumentResolverProtocol`` decode and validate returned documents and can
/// cache them. Other DID methods are unsupported.
///
/// ## Example
///
/// ```swift
/// var resolver = DIDResolver(
///     options: DIDResolverOptions(didCache: MemoryCache())
/// )
/// let document = try await resolver.resolve(
///     did: "did:plc:abcdefghijklmnopqrstuvwx"
/// )
/// 
/// print(document.id)
/// ```
public struct DIDResolver: DIDDocumentResolverProtocol, Sendable {

    /// The resolver used for each supported AT Protocol DID method.
    private let methods: [DIDMethod: DIDDocumentResolverProtocol]

    /// The cache used by decoded DID document resolution. Optional.
    ///
    /// Raw document resolution bypasses this cache. The protocol extension consults
    /// it from ``DIDDocumentResolverProtocol/resolve(did:forceRefresh:)`` and updates
    /// it after successful resolution and validation.
    public var didCache: DIDCache?

    /// Creates an instance of `DIDResolver`.
    ///
    /// - Parameters:
    ///   - options: The timeout, PLC directory, and cache configuration. Optional.
    ///     Defaults to `nil`.
    ///   - urlSession: The URL session used for DID document requests. Defaults to `.shared`.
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

    /// Fetches the raw DID document using the resolver for the DID's method.
    ///
    /// This method does not decode, validate, or cache the response. Call
    /// ``DIDDocumentResolverProtocol/resolve(did:forceRefresh:)`` for a validated,
    /// cache-aware `DIDDocument`.
    ///
    /// - Parameter did: The decentralized identifier (DID) to resolve.
    /// - Returns: The raw DID document JSON.
    ///
    /// - Throws: An error if `did` is malformed, its method is unsupported, or the
    ///   selected method resolver cannot retrieve its document.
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
