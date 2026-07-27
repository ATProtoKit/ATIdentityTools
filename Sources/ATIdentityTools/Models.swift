//
//  Models.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-10.
//

import Foundation
import ATCommonWeb

/// A list of options as a result of resolving a handle.
public struct HandleResolverOptions: Sendable {

    /// The amount of seconds before the request times out. Optional.
    public let timeout: Int?

    /// An array of backup nameservers for the identity. Optional.
    public let backupNameservers: [String]?

    /// Creates an instance of `HandleResolverOptions` with handle resolver options.
    ///
    /// - Parameters:
    ///   - timeout: The number of seconds before a request times out. Optional. Defaults to `nil`.
    ///   - backupNameservers: Backup nameserver host names or IP addresses. Optional. Defaults to `nil`.
    public init(timeout: Int? = nil, backupNameservers: [String]? = nil) {
        self.timeout = timeout
        self.backupNameservers = backupNameservers
    }
}

/// A list of options as a result of resolving a decentralized identifier (DID).
public struct DIDResolverOptions: Sendable {

    /// The amount of seconds before the request times out. Optional.
    public let timeout: Int?

    /// The URL of the `did:plc`. Optional.
    public let plcURL: URL?

    /// A model that caches decentralized identifiers (DIDs).
    public let didCache: DIDCache?

    /// Create an instance `DIDResolverOptions` with decentralized identifier (DID) resolver options.
    ///
    /// - Parameters:
    ///   - timeout: The number of seconds before a request times out. Optional. Defaults to `nil`.
    ///   - plcURL: The PLC directory URL. Optional. Defaults to `nil`.
    ///   - didCache: The DID document cache. Optional. Defaults to `nil`.
    public init(timeout: Int? = nil, plcURL: URL? = nil, didCache: DIDCache? = nil) {
        self.timeout = timeout
        self.plcURL = plcURL
        self.didCache = didCache
    }
}

/// A verified AT Protocol identity.
public struct VerifiedIdentity: Sendable, Equatable {

    /// The normalized handle.
    public let handle: String

    /// The decentralized identifier (DID).
    public let did: String

    /// The validated Personal Data Server (PDS) URL.
    public let pds: URL

    /// Initializes a verified identity.
    ///
    /// - Parameters:
    ///   - handle: The normalized handle.
    ///   - did: The decentralized identifier (DID).
    ///   - pds: The validated Personal Data Server (PDS) URL.
    public init(handle: String, did: String, pds: URL) {
        self.handle = handle
        self.did = did
        self.pds = pds
    }
}

/// A container of an AT Protocol identity.
public struct ATProtoData {

    /// The decentralized identifier (DID) of the identity.
    public let did: String

    /// The identity's signing key.
    public let signingKey: String

    /// The identiy's handle.
    public let handle: String

    /// The identity's Personal Data Server (PDS).
    public let pds: String
}

/// A structure that contains the result of a DID cache.
public struct CacheResult {

    /// The decentralized identifier (DID) of the identity.
    public let did: String

    /// THe DID document attached to the identity.
    public let didDocument: DIDDocument

    /// The date and time the cache as been updated.
    public let updatedAt: Date

    /// Determines if the cache is stale.
    public let isStale: Bool

    /// Determines whether the cache has expired.
    public let isExpired: Bool
}

/// A protocol used to manage caches for decentralized identifiers (DIDs).
public protocol DIDCache: Sendable {

    /// Caches the given DID document, optionally using a previous cache result.
    ///
    /// - Parameters:
    ///   - did: The decentralized identifier (DID).
    ///   - didDocument: The DID document.
    ///   - previousCache: The previous instance of `CacheResult`, containing the previous cache. Optional.
    mutating func cacheDID(_ did: String, didDocument: DIDDocument, previousCache: CacheResult?) async throws

    /// Checks if the decentralized identifier (DID) is in the cache.
    ///
    /// - Parameter did: The decentralized identifier (DID).
    /// - Returns: An instance of `CacheResult`, containing
    func checkCache(from did: String) async throws -> CacheResult?

    /// Refreshes a cache from a given decentralized identifier (DID).
    ///
    /// - Parameters:
    ///   - did: The decentralized identifier (DID).
    ///   - didDocument: An asyncronous closure with respect to the DID Document. Returns an instance
    ///   of `DIDDocument`.
    ///   - previousCache: The previous instance of `CacheResult`, containing the previous cache. Optional.
    mutating func refreshCache(from did: String, didDocument: @escaping () async throws -> DIDDocument?, previousCache: CacheResult?) async throws

    /// Clears the cache entry for the given decentralized identifier (DID).
    ///
    /// - Parameter did: The decentralized identifier (DID) to clear.
    mutating func clearEntry(did: String) async throws
}
