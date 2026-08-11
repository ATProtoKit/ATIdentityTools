//
//  IdentityResolver.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2026-07-26.
//

import Foundation
import DIDCore

/// Resolves and verifies an AT Protocol identity from a handle.
///
/// Verification begins with forward handle resolution, then resolves the resulting
/// DID document and requires all of the following:
///
/// - The document identifier exactly matches the resolved decentralized identifier (DID).
/// - An `alsoKnownAs` entry exactly claims the normalized handle as an `at://` URI.
/// - The document contains a valid AT Protocol signing key.
/// - The document advertises an HTTPS root URL for its Personal Data Server (PDS).
///
/// This bidirectional check prevents a handle's discovery record alone from being
/// treated as proof that the DID controls the handle.
///
/// ## Example
///
/// ```swift
/// var resolver = IdentityResolver(
///     handleOptions: HandleResolverOptions(timeout: 5),
///     didOptions: DIDResolverOptions(didCache: MemoryCache())
/// )
/// let identity = try await resolver.resolveVerifiedIdentity(
///     handle: "lucy.example.com"
/// )
/// 
/// print(identity.did)
/// print(identity.pds)
/// ```
public struct IdentityResolver: Sendable {

    /// The handle resolver used for forward resolution.
    private let handleResolver: HandleResolver

    /// The Decentralized Identifier (DID) resolver used for DID document resolution.
    private var didResolver: DIDResolver

    /// Creates an instance of `IdentityResolver`.
    ///
    /// - Parameters:
    ///   - handleOptions: The handle-resolution configuration. Optional. Defaults to `nil`.
    ///   - didOptions: The decentralized identifier (DID) resolution and cache configuration. Optional.
    /// Defaults to `nil`.
    public init(
        handleOptions: HandleResolverOptions? = nil,
        didOptions: DIDResolverOptions? = nil
    ) {
        self.handleResolver = HandleResolver(options: handleOptions)
        self.didResolver = DIDResolver(options: didOptions)
    }

    /// Creates an instance of `IdentityResolver` with injectable resolver implementations.
    ///
    /// - Parameters:
    ///   - handleResolver: The handle resolver.
    ///   - didResolver: The Decentralized Identifier (DID) resolver.
    internal init(handleResolver: HandleResolver, didResolver: DIDResolver) {
        self.handleResolver = handleResolver
        self.didResolver = didResolver
    }

    /// Resolves a handle and verifies its corresponding DID document.
    ///
    /// - Parameters:
    ///   - handle: The domain handle to normalize, resolve, and verify.
    ///   - forceRefresh: Whether to bypass a cached DID document. Defaults to `false`.
    /// - Returns: A verified identity containing the normalized handle, resolved
    /// decentralized identifier (DID), and validated PDS URL.
    ///
    /// - Throws: An error if handle or DID resolution fails, the DID document is
    ///   invalid, the reverse handle claim does not match, the signing key is invalid,
    ///   or the PDS endpoint is missing or unsafe.
    public mutating func resolveVerifiedIdentity(
        handle: String,
        forceRefresh: Bool = false
    ) async throws -> VerifiedIdentity {
        let normalizedHandle = try HandleResolver.normalize(handle: handle)
        guard let did = try await handleResolver.resolve(handle: normalizedHandle) else {
            throw VerifiedIdentityError.didNotFound(handle: normalizedHandle)
        }

        let didDocument = try await didResolver.resolve(
            did: did,
            forceRefresh: forceRefresh
        )

        guard didDocument.id.description == did else {
            throw ATIdentityToolsError.didDocumentIDMismatch(
                expected: did,
                actual: didDocument.id.description
            )
        }

        try Self.validateHandleClaim(
            in: didDocument,
            normalizedHandle: normalizedHandle,
            did: did
        )
        try Self.validateSigningKey(in: didDocument, did: did)
        let pds = try Self.validatedPDSURL(in: didDocument, did: did)

        return VerifiedIdentity(handle: normalizedHandle, did: did, pds: pds)
    }

    /// Validates the reverse handle claim in a DID document.
    ///
    /// - Parameters:
    ///   - didDocument: The DID document.
    ///   - normalizedHandle: The normalized handle.
    ///   - did: The resolved Decentralized Identifier (DID).
    ///
    /// - Throws: `VerifiedIdentityError.handleClaimMismatch` when no exact clean claim exists.
    private nonisolated static func validateHandleClaim(
        in didDocument: DIDDocument,
        normalizedHandle: String,
        did: String
    ) throws {
        let expectedClaim = "at://\(normalizedHandle)"
        guard didDocument.alsoKnownAs?.contains(where: { claim in
            return claim.absoluteString == expectedClaim
        }) == true else {
            throw VerifiedIdentityError.handleClaimMismatch(
                handle: normalizedHandle,
                did: did
            )
        }
    }

    /// Validates the AT Protocol signing key in a DID document.
    ///
    /// - Parameters:
    ///   - didDocument: The DID document.
    ///   - did: The resolved Decentralized Identifier (DID).
    ///
    /// - Throws: `VerifiedIdentityError.invalidSigningKey` when the key is absent or malformed.
    private nonisolated static func validateSigningKey(
        in didDocument: DIDDocument,
        did: String
    ) throws {
        guard didDocument.atProtocolVerificationMethod != nil else {
            throw VerifiedIdentityError.invalidSigningKey(
                did: did,
                reason: "The AT Protocol verification method is missing or invalid."
            )
        }

        do {
            _ = try ATProtocolDataUtilities.getDIDKey(didDocument: didDocument)
        } catch {
            throw VerifiedIdentityError.invalidSigningKey(
                did: did,
                reason: error.localizedDescription
            )
        }
    }

    /// Extracts and validates the AT Protocol PDS service URL.
    ///
    /// - Parameters:
    ///   - didDocument: The DID document.
    ///   - did: The resolved Decentralized Identifier (DID).
    /// - Returns: A secure root Personal Data Server (PDS) URL.
    ///
    /// - Throws: A `VerifiedIdentityError` when the PDS service or URL is invalid.
    private nonisolated static func validatedPDSURL(
        in didDocument: DIDDocument,
        did: String
    ) throws -> URL {
        guard didDocument.atProtocolPDSService != nil else {
            throw VerifiedIdentityError.invalidPDSService(did: did)
        }

        do {
            return try didDocument.validatedATProtocolPDSURL()
        } catch {
            let value = didDocument.atProtocolPDSService?
                .serviceEndpoint
                .url?
                .absoluteString ?? "unknown"
            throw VerifiedIdentityError.invalidPDSURL(
                url: value,
                reason: error.localizedDescription
            )
        }
    }
}
