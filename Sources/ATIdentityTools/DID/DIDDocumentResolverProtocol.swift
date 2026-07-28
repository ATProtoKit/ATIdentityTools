//
//  DIDDocumentResolverProtocol.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-19.
//

import Foundation
import ATCryptography
import DIDCore

/// A protocol used for resolving DID Documents.
public protocol DIDDocumentResolverProtocol: Sendable {

    /// A cache related to decentralized identifiers (DIDs).
    var didCache: DIDCache? { get set }

    /// Retrieves the raw DID Document JSON.
    ///
    /// - Parameter did: The decentralized identifier (DID) attached to the DID Document.
    /// - Returns: A raw JSON object, containing the DID Document.
    ///
    /// - Throws: An error if the resolution fails.
    func resolveRawDIDDocument(did: String) async throws -> String

}

extension DIDDocumentResolverProtocol {

    /// Decodes and validates a raw DID document.
    ///
    /// - Parameters:
    ///   - didDocumentJSON: The raw DID document JSON.
    ///   - did: The decentralized identifier (DID) requested from the resolver.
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
    /// - Parameter did: The decentralized identifier (DID) to resolve.
    /// - Returns: The decoded and validated DID document.
    ///
    /// - Throws: A resolution, decoding, or validation error.
    public func resolveWithoutCaching(did: String) async throws -> DIDDocument {
        let rawJSON = try await self.resolveRawDIDDocument(did: did)
        return try await self.validateDIDDocument(rawJSON, did: did)
    }

    /// Resolves a DID document from the network and replaces its cached entry.
    ///
    /// - Parameter did: The decentralized identifier (DID) to refresh.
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

    /// Resolves a DID document, using a cached value when permitted.
    ///
    /// A stale entry is refreshed before this method returns, so callers receive the new document rather
    /// than waiting for a refresh and then receiving the old value.
    ///
    /// - Parameters:
    ///   - did: The decentralized identifier (DID) to resolve.
    ///   - forceRefresh: Whether to bypass a cached value. Defaults to `false`.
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

    /// Resolves the AT Protocol metadata from a DID document.
    ///
    /// - Parameters:
    ///   - did: The decentralized identifier (DID) to resolve.
    ///   - forceRefresh: Whether to bypass a cached value. Defaults to `false`.
    /// - Returns: The complete AT Protocol identity data.
    ///
    /// - Throws: A resolution, validation, or parsing error.
    public mutating func resolveATProtocolData(
        for did: String,
        forceRefresh: Bool = false
    ) async throws -> ATProtoData {
        let didDocument = try await resolve(did: did, forceRefresh: forceRefresh)

        return try ATProtocolDataUtilities.parseToATProtoDocument(didDocument: didDocument)
    }

    /// Resolves the `did:key` signing key for a DID.
    ///
    /// - Parameters:
    ///   - did: The decentralized identifier (DID).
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

    /// Determines whether a signature is valid for a DID.
    ///
    /// - Parameters:
    ///   - did: The decentralized identifier (DID).
    ///   - data: The original signed data.
    ///   - signature: The signature to verify.
    ///   - forceRefresh: Whether to bypass a cached value. Defaults to `false`.
    /// - Returns: `true` when the signature is valid.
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
