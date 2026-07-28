//
//  Errors.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-10.
//

import Foundation

/// Errors that can occur with respect to identities.
public enum ATIdentityToolsError: Error, Sendable, LocalizedError, CustomStringConvertible {

    /// The JSON object is invalid.
    case invalidJSON

    /// The decentralized identifier (DID) was not found.
    ///
    /// - Parameter did: The decentralized identifier (DID) that wasn't found.
    case didNotFound(did: String)

    /// The decentralized identifier (DID) was not formatted properly.
    ///
    /// - Parameter did: The decentralized identifier (DID) that was poorly formatted.
    case poorlyFormattedDID(did: String)

    /// The `did` method used is not supported.
    ///
    /// - Parameter didMethod: The method the `did` is using.
    case unsupportedDIDMethod(didMethod: String)

    /// The DID document is poorly formatted.
    ///
    /// - Parameter did: The decentralized identifier (DID) that the DID Document is linked to.
    case poorlyFormattedDIDDocument(did: String)

    /// The provided DID document is incomplete.
    ///
    /// - Parameter did: The decentralized identifier (DID) that the DID Document is linked to.
    case incompleteDIDDocument(did: String)

    /// The web path for the `did:web` is unsupported.
    ///
    /// - Parameter did: The `did:web` that contains the unsupported web path.
    case unsupportedDIDWebPath(did: String)

    /// The `did:web` contains a remote port that AT Protocol identity resolution does not permit.
    ///
    /// - Parameter did: The unsupported `did:web` value.
    case unsupportedDIDWebPort(did: String)

    /// The DID document identifier does not match the requested DID.
    ///
    /// - Parameters:
    ///   - expected: The requested DID.
    ///   - actual: The identifier in the DID document.
    case didDocumentIDMismatch(expected: String, actual: String)

    public var errorDescription: String? {
        switch self {
            case .invalidJSON:
                return "The JSON object is invalid."
            case .didNotFound(let did):
                return "The DID, '\(did)', was not found."
            case .poorlyFormattedDID(let did):
                return "The DID, '\(did)', was not formatted properly."
            case .unsupportedDIDMethod(let didMethod):
                return "'did:\(didMethod)' is not supported."
            case .poorlyFormattedDIDDocument(let did):
                return "The DID Document for '\(did)' was poorly formatted."
            case .incompleteDIDDocument(let did):
                return "The DID Document for '\(did)' is incomplete."
            case .unsupportedDIDWebPath(let did):
                return "The web path for '\(did)' is unsupported."
            case .unsupportedDIDWebPort(let did):
                return "The remote port in '\(did)' is unsupported for AT Protocol identity resolution."
            case .didDocumentIDMismatch(let expected, let actual):
                return "The DID document identifier '\(actual)' does not match the requested DID '\(expected)'."
        }
    }

    public var description: String {
        return errorDescription ?? String(describing: self)
    }
}

/// Errors that can occur with respect to ``ATProtoData``.
public enum ATProtoDocumentError: Error, Sendable, LocalizedError, CustomStringConvertible {

    /// The key type is unsupported.
    ///
    /// - Parameter didKeyType: The `did:key` type.
    case unsupportedKeyType(didKeyType: String)

    /// The signing key has not been found.
    case signingKeyNotFound

    public var errorDescription: String? {
        switch self {
            case .unsupportedKeyType(let didKeyType):
                return "Unsupported did:key type: \(didKeyType)"
            case .signingKeyNotFound:
                return "Signing key not found."
        }
    }

    public var description: String {
        return errorDescription ?? String(describing: self)
    }
}

/// Errors that can occur when validating decentralized identifiers (DIDs).
public enum DIDResolverError: Error, Sendable, LocalizedError, CustomStringConvertible {

    /// The URL request failed.
    case requestFailed(resolver: String, code: Int, message: String)

    public var errorDescription: String? {
        switch self {
            case .requestFailed(let resolver, let code, let message):
                return "Request to \(resolver) failed with status code \(code): \(message)"
        }
    }

    public var description: String {
        return errorDescription ?? String(describing: self)
    }
}

/// Errors that can occur while resolving handles.
public enum HandleResolverError: Error, Sendable, Equatable, LocalizedError, CustomStringConvertible {

    /// The handle does not include a valid Decentralized Identifier (DID).
    ///
    /// - Parameter handle: The invalid handle.
    case didNotFound(handle: String)

    /// The handle is not syntactically valid.
    ///
    /// - Parameter handle: The invalid handle.
    case invalidHandle(handle: String)

    /// DNS returned more than one distinct valid Decentralized Identifier (DID).
    ///
    /// - Parameter handle: The handle with conflicting DNS records.
    case conflictingDNSRecords(handle: String)

    /// Every available handle-resolution strategy failed operationally.
    ///
    /// - Parameters:
    ///   - handle: The normalized handle.
    ///   - failures: The strategy-specific failure diagnostics.
    case resolutionFailed(handle: String, failures: [HandleResolutionFailure])

    /// None of the configured backup nameservers could be resolved to an IP address.
    ///
    /// - Parameters:
    ///   - nameservers: The configured backup nameserver host names.
    ///   - reasons: The address-family or nameserver-specific failure descriptions.
    case backupNameserverResolutionFailed(nameservers: [String], reasons: [String])

    public var errorDescription: String? {
        switch self {
            case .didNotFound(let handle):
                return "No DID found for handle: \(handle)"
            case .invalidHandle(let handle):
                return "The handle '\(handle)' is invalid."
            case .conflictingDNSRecords(let handle):
                return "DNS returned conflicting DIDs for handle: \(handle)"
            case .resolutionFailed(let handle, let failures):
                let details = failures
                    .map { "\($0.method.rawValue): \($0.message)" }
                    .joined(separator: "; ")
                return "Every available resolution strategy failed for '\(handle)' (\(details))."
            case .backupNameserverResolutionFailed(let nameservers, let reasons):
                let details = reasons.isEmpty ? "No address records were returned." : reasons.joined(separator: "; ")
                return "No IP address could be resolved for backup nameservers " +
                    "'\(nameservers.joined(separator: ", "))': \(details)"
        }
    }

    public var description: String {
        return errorDescription ?? String(describing: self)
    }
}

/// Errors that can occur while establishing bidirectional AT Protocol identity relationships.
public enum VerifiedIdentityError: Error, Sendable, Equatable, LocalizedError, CustomStringConvertible {

    /// Handle resolution did not return a Decentralized Identifier (DID).
    ///
    /// - Parameter handle: The normalized handle.
    case didNotFound(handle: String)

    /// The DID document does not claim the resolved handle with a clean `at://` URI.
    ///
    /// - Parameters:
    ///   - handle: The normalized handle.
    ///   - did: The resolved Decentralized Identifier (DID).
    case handleClaimMismatch(handle: String, did: String)

    /// The AT Protocol signing key is missing or malformed.
    ///
    /// - Parameters:
    ///   - did: The resolved Decentralized Identifier (DID).
    ///   - reason: A concise description of the key validation failure.
    case invalidSigningKey(did: String, reason: String)

    /// The AT Protocol PDS service is missing or malformed.
    ///
    /// - Parameter did: The resolved Decentralized Identifier (DID).
    case invalidPDSService(did: String)

    /// The Personal Data Server (PDS) service URL is not safe for production identity verification.
    ///
    /// - Parameters:
    ///   - url: The rejected Personal Data Server (PDS) URL.
    ///   - reason: A concise description of the URL validation failure.
    case invalidPDSURL(url: String, reason: String)

    public var errorDescription: String? {
        switch self {
            case .didNotFound(let handle):
                return "No DID was found for handle '\(handle)'."
            case .handleClaimMismatch(let handle, let did):
                return "The DID document for '\(did)' does not claim the handle '\(handle)'."
            case .invalidSigningKey(let did, let reason):
                return "The DID document for '\(did)' has no valid AT Protocol signing key: \(reason)"
            case .invalidPDSService(let did):
                return "The DID document for '\(did)' has no valid AT Protocol PDS service."
            case .invalidPDSURL(let url, let reason):
                return "The PDS URL '\(url)' is not a secure root URL: \(reason)"
        }
    }

    public var description: String {
        return errorDescription ?? String(describing: self)
    }
}

/// Errors that can occur with respect to timeouts.
public enum TimeoutError: Error, Sendable, LocalizedError, CustomStringConvertible {

    /// The request has timed out.
    case timeout

    public var errorDescription: String? {
        switch self {
            case .timeout:
                return "The request has timed out."
        }
    }

    public var description: String {
        return errorDescription ?? String(describing: self)
    }
}
