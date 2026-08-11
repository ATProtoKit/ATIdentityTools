//
//  DIDDocumentResolverProtocol.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-19.
//

import Foundation
import ATCryptography
import DIDCore

/// Defines a source of raw DID documents and provides validated, cache-aware resolution.
///
/// Conforming types implement ``resolveRawDIDDocument(did:)`` for their retrieval
/// mechanism and expose a mutable cache. The extension builds on that primitive to
/// decode W3C DID documents, ensure that the returned document identifier matches
/// the requested decentralized identifier (DID), enforce W3C structural requirements, and manage
/// cache freshness.
///
/// ## Example
///
/// Generic code can use the validated resolution operations with every conforming
/// resolver:
///
/// ```swift
/// func loadDocument<Resolver: DIDDocumentResolverProtocol>(
///     using resolver: inout Resolver,
///     did: String
/// ) async throws -> DIDDocument {
///     return try await resolver.resolve(did: did)
/// }
/// ```
public protocol DIDDocumentResolverProtocol: Sendable {

    /// The cache used for decoded and validated DID documents. Optional.
    ///
    /// Set this property to `nil` to disable caching. Raw document resolution never
    /// reads or writes the cache.
    var didCache: DIDCache? { get set }

    /// Retrieves the raw JSON representation of a DID document.
    ///
    /// Implementations should retrieve only the requested DID. Decoding, identifier
    /// matching, W3C validation, and caching are performed by the extension methods.
    ///
    /// - Parameter did: The decentralized identifier (DID) to resolve.
    /// - Returns: The raw DID document JSON.
    ///
    /// - Throws: An error if the DID is invalid, unsupported, missing, or cannot be retrieved.
    func resolveRawDIDDocument(did: String) async throws -> String

}

extension DIDDocumentResolverProtocol {

    /// Decodes a raw DID document and validates it for the requested DID.
    ///
    /// - Parameters:
    ///   - didDocumentJSON: The raw DID document JSON.
    ///   - did: The DID requested from the resolver.
    /// - Returns: The decoded, identifier-matched, W3C-compliant DID document.
    ///
    /// - Throws: A decoding, identifier mismatch, or DID document validation error.
    public func validateDIDDocument(_ didDocumentJSON: String, did: String) async throws -> DIDDocument {
        guard let jsonData = didDocumentJSON.data(using: .utf8) else {
            throw ATIdentityToolsError.invalidJSON
        }

        let decoder = JSONDecoder()
        let didDocument = try decoder.decode(DIDDocument.self, from: jsonData)

        guard didDocument.id.description == did else {
            throw ATIdentityToolsError.didDocumentIDMismatch(
                expected: did,
                actual: didDocument.id.description
            )
        }

        try didDocument.validateW3CCompliance()
        return didDocument
    }

    /// Resolves and validates a DID document without reading or writing a cache.
    ///
    /// - Parameter did: DID to resolve.
    /// - Returns: The decoded and validated DID document.
    ///
    /// - Throws: A resolution, decoding, or validation error.
    public func resolveWithoutCaching(did: String) async throws -> DIDDocument {
        let rawJSON = try await self.resolveRawDIDDocument(did: did)
        return try await self.validateDIDDocument(rawJSON, did: did)
    }

    /// Resolves a DID document without reading the cache, then stores the result.
    ///
    /// If caching is disabled, this method still performs uncached resolution and
    /// validation. A failed resolution leaves an existing cached value unchanged.
    ///
    /// - Parameter did: DID to refresh.
    /// - Returns: The refreshed DID document.
    ///
    /// - Throws: A resolution, decoding, validation, or cache error.
    public mutating func refreshCache(did: String) async throws -> DIDDocument {
        let document = try await resolveWithoutCaching(did: did)
        if var cache = didCache {
            try await cache.store(document, for: did)
            didCache = cache
        }
        return document
    }

    /// Resolves and validates a DID document, using its cached value when permitted.
    ///
    /// A fresh entry is returned immediately. Stale and expired entries are resolved
    /// again before this method returns. Passing `true` for `forceRefresh` bypasses
    /// the cache lookup. When resolution reports that the DID was not found, the
    /// resolver removes its cached entry.
    ///
    /// - Parameters:
    ///   - did: The DID to resolve.
    ///   - forceRefresh: Determines whether to bypass a cached value. Defaults to `false`.
    /// - Returns: The resolved and validated DID document.
    ///
    /// - Throws: A resolution, decoding, validation, or cache error.
    public mutating func resolve(did: String, forceRefresh: Bool = false) async throws -> DIDDocument {
        if !forceRefresh, let cache = didCache, let result = try await cache.entry(for: did) {
            switch result.freshness {
                case .fresh:
                    return result.didDocument
                case .stale:
                    return try await refreshCache(did: did)
                case .expired:
                    break
            }
        }

        do {
            return try await refreshCache(did: did)
        } catch let error as ATIdentityToolsError {
            if case .didNotFound = error, var cache = didCache {
                try await cache.removeValue(for: did)
                didCache = cache
            }
            throw error
        } catch {
            throw error
        }
    }

    /// Resolves the AT Protocol identity metadata in a DID document.
    ///
    /// - Parameters:
    ///   - did: The DID to resolve.
    ///   - forceRefresh: Determines whether to bypass a cached value. Defaults to `false`.
    /// - Returns: The DID, signing key, handle, and Personal Data Server (PDS)
    ///   endpoint parsed from the validated document.
    ///
    /// - Throws: A resolution, validation, or parsing error.
    public mutating func resolveATProtocolData(
        for did: String,
        forceRefresh: Bool = false
    ) async throws -> ATProtoData {
        let didDocument = try await resolve(did: did, forceRefresh: forceRefresh)

        return try ATProtocolDataUtilities.parseToATProtoDocument(didDocument: didDocument)
    }

    /// Resolves the signing key for a DID.
    ///
    /// A `did:key` value is already a self-contained signing key and is returned
    /// unchanged. Other DID methods are resolved to a document, from which the AT
    /// Protocol verification method is extracted.
    ///
    /// - Parameters:
    ///   - did: The DID.
    ///   - forceRefresh: Whether to bypass a cached value. Defaults to `false`.
    /// - Returns: The signing key.
    ///
    /// - Throws: A resolution or signing-key parsing error.
    public mutating func resolveSigningKey(
        for did: String,
        forceRefresh: Bool = false
    ) async throws -> String {
        if did.starts(with: "did:key:") {
            return did
        } else {
            let didDocument = try await resolve(did: did, forceRefresh: forceRefresh)
            return try ATProtocolDataUtilities.getDIDKey(
                didDocument: didDocument
            )
        }
    }

    /// Verifies a signature using the signing key associated with a DID.
    ///
    /// - Parameters:
    ///   - did: The DID.
    ///   - data: The original signed data.
    ///   - signature: The signature to verify.
    ///   - forceRefresh: Whether to bypass a cached value. Defaults to `false`.
    /// - Returns: `true` if the signature is valid, or `false` if not.
    ///
    /// - Throws: A resolution, parsing, or cryptographic verification error.
    public mutating func isSignatureValid(
        for did: String,
        data: Data,
        signature: Data,
        forceRefresh: Bool = false
    ) async throws -> Bool {
        let signingKey = try await resolveSigningKey(for: did, forceRefresh: forceRefresh)
        return try await SignatureVerifier.verifySignature(
            didKey: signingKey,
            data: [UInt8](data),
            signature: [UInt8](signature)
        )
    }
}
