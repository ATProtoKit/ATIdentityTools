//
//  IdentityResolver.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2026-07-26.
//

import Foundation
import ATCommonWeb

/// Resolves and verifies both directions of an AT Protocol identity relationship.
public struct IdentityResolver {

    /// The handle resolver used for forward resolution.
    private let handleResolver: HandleResolver

    /// The Decentralized Identifier (DID) resolver used for DID document resolution.
    private var didResolver: DIDResolver

    /// Creates an instance of `IdentityResolver`.
    ///
    /// - Parameters:
    ///   - handleOptions: Handle resolution options. Optional. Defaults to `nil`.
    ///   - didOptions: Decentralized Identifier (DID) resolution options. Optional. Defaults to `nil`.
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

    /// Resolves a handle and verifies the corresponding DID document's reverse claim and AT Protocol data.
    ///
    /// - Parameters:
    ///   - handle: The user-entered handle.
    ///   - willForceRefresh: Whether to bypass the DID document cache. Defaults to `false`.
    /// - Returns: The normalized handle, Decentralized Identifier (DID), and validated
    /// Personal Data Server (PDS) URL.
    ///
    /// - Throws: A handle, Decentralized Identifier (DID) resolution, DID document, or
    /// `VerifiedIdentityError` validation error.
    public mutating func resolveVerifiedIdentity(
        handle: String,
        willForceRefresh: Bool = false
    ) async throws -> VerifiedIdentity {
        let normalizedHandle = try HandleResolver.normalize(handle: handle)
        guard let did = try await handleResolver.resolve(handle: normalizedHandle) else {
            throw VerifiedIdentityError.didNotFound(handle: normalizedHandle)
        }

        let didDocument = try await didResolver.resolve(
            did: did,
            willForceRefresh: willForceRefresh
        )

        guard didDocument.id == did else {
            throw ATIdentityToolsError.didDocumentIDMismatch(
                expected: did,
                actual: didDocument.id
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
        guard didDocument.alsoKnownAs?.contains(expectedClaim) == true else {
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
        let validMethod = didDocument.verificationMethod?.first { method in
            let hasValidID = method.id == "#atproto" || method.id == "\(did)#atproto"
            let hasValidType = method.type == "Multikey" ||
                method.type == "EcdsaSecp256r1VerificationKey2019" ||
                method.type == "EcdsaSecp256k1VerificationKey2019"
            return hasValidID &&
                hasValidType &&
                method.controller == did &&
                method.multibasePublicKey.hasPrefix("z")
        }

        guard validMethod != nil,
              (try? ATProtocolDataUtilities.getDIDKey(didDocument: didDocument)) != nil else {
            throw VerifiedIdentityError.invalidSigningKey(did: did)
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
        guard let service = didDocument.service?.first(where: {
            ($0.id == "#atproto_pds" || $0.id == "\(did)#atproto_pds") &&
                $0.type == "AtprotoPersonalDataServer"
        }) else {
            throw VerifiedIdentityError.invalidPDSService(did: did)
        }

        guard let components = URLComponents(string: service.serviceEndpoint),
              components.scheme?.lowercased() == "https",
              let host = components.host,
              !host.isEmpty,
              components.user == nil,
              components.password == nil,
              components.query == nil,
              components.fragment == nil,
              components.path.isEmpty || components.path == "/",
              let url = components.url else {
            throw VerifiedIdentityError.invalidPDSURL(url: service.serviceEndpoint)
        }

        return url
    }
}
