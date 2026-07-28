//
//  ATProtocolDataUtilities.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-11.
//

import Foundation
import ATCryptography
import DIDCore

/// A utility namespace for parsing and extracting AT Protocol-related data from a `DIDDocument`.
public enum ATProtocolDataUtilities {

    /// Retrieves the `did:key` from the DID document.
    ///
    /// - Parameter didDocument: The DID Document.
    /// - Returns: The `did:key`.
    ///
    /// - Throws: `ATProtoDocumentError.signingKeyNotFound` when no AT Protocol signing method exists,
    /// or a key parsing error when the verification material is malformed.
    public static func getDIDKey(didDocument: DIDDocument) throws -> String {
        guard let signingKey = didDocument.atProtocolVerificationMethod,
              let multibasePublicKey = signingKey.multibasePublicKey else {
            throw ATProtoDocumentError.signingKeyNotFound
        }
        return try Self.getDIDKeyFromMultibase(
            signingKey: (
                type: signingKey.type,
                multibasePublicKey: multibasePublicKey
            )
        )
    }

    /// Retrieves the `did:key` from the multibase public key.
    ///
    /// - Parameter signingKey: A tuple containing the type and multibase public key.
    /// - Returns: The corresponding `did:key`.
    ///
    /// - Throws: A multibase, key parsing, or unsupported key type error.
    public static func getDIDKeyFromMultibase(signingKey: (type: String, multibasePublicKey: String)) throws -> String {
        let keyBytes = try Multibase.multibaseToBytes(multibase: signingKey.multibasePublicKey)

        switch signingKey.type {
            case "EcdsaSecp256r1VerificationKey2019":
                return try DIDKey.formatDIDKey(jwtAlgorithm: p256JWTAlgorithm, keyBytes: keyBytes)
            case "EcdsaSecp256k1VerificationKey2019":
                return try DIDKey.formatDIDKey(jwtAlgorithm: k256JWTAlgorithm, keyBytes: keyBytes)
            case "Multikey":
                let parsedMultikey = try DIDKey.parseMultikey(signingKey.multibasePublicKey)
                return try DIDKey.formatDIDKey(jwtAlgorithm: parsedMultikey.jwtAlgorithm, keyBytes: parsedMultikey.keyBytes)
            default:
                throw ATProtoDocumentError.unsupportedKeyType(didKeyType: signingKey.type)
        }
    }

    /// Parses a `DIDDocument` to produce a complete `ATProtoData` object.
    ///
    /// - Parameter didDocument: The DID document containing AT Protocol metadata.
    /// - Returns: A fully populated `ATProtoData` value.
    ///
    /// - Throws: A DID document validation or signing-key parsing error.
    public static func parseToATProtoDocument(didDocument: DIDDocument) throws -> ATProtoData {
        try didDocument.validateATProtocolCompliance()

        let did = didDocument.id.description
        let signingKey = try Self.getDIDKey(didDocument: didDocument)

        guard let handle = didDocument.atProtocolHandle else {
            throw DIDDocumentValidatorError.missingOrInvalidHandle
        }
        guard let pds = didDocument.atProtocolPDSService?.serviceEndpoint.url?.absoluteString else {
            throw DIDDocumentValidatorError.missingPDS
        }

        return ATProtoData(did: did, signingKey: signingKey, handle: handle, pds: pds)
    }
}
