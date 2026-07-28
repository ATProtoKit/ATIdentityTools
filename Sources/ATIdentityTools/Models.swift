//
//  Models.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-10.
//

import Foundation
import DIDCore

/// A list of options as a result of resolving a handle.
public struct HandleResolverOptions: Sendable {

    /// Optional. The number of seconds before the request times out.
    public let timeout: Int?

    /// Optional. An array of backup nameservers for the identity.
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

/// A handle-resolution strategy.
public enum HandleResolutionMethod: String, Sendable, Equatable {

    /// The `_atproto` DNS TXT record lookup.
    case dns

    /// The HTTPS `.well-known/atproto-did` lookup.
    case http

    /// A DNS TXT lookup through configured backup nameservers.
    case backupDNS
}

/// A diagnostic record for a failed handle-resolution strategy.
public struct HandleResolutionFailure: Sendable, Equatable {

    /// The strategy that failed.
    public let method: HandleResolutionMethod

    /// A concise description of the failure.
    public let message: String

    /// Creates a handle-resolution failure.
    ///
    /// - Parameters:
    ///   - method: The strategy that failed.
    ///   - message: A concise description of the failure.
    public init(method: HandleResolutionMethod, message: String) {
        self.method = method
        self.message = message
    }
}

/// A list of options as a result of resolving a decentralized identifier (DID).
public struct DIDResolverOptions: Sendable {

    /// The number of seconds before the request times out. Optional.
    public let timeout: Int?

    /// The `did:plc` directory URL. Optional.
    public let plcURL: URL?

    /// A cache for DID documents. Optional.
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
public struct ATProtoData: Sendable, Equatable {

    /// The decentralized identifier (DID) of the identity.
    public let did: String

    /// The identity's signing key.
    public let signingKey: String

    /// The identity's handle.
    public let handle: String

    /// The identity's Personal Data Server (PDS).
    public let pds: String

    /// Creates an instance of `ATProtoData`.
    ///
    /// - Parameters:
    ///   - did: The decentralized identifier (DID).
    ///   - signingKey: The identity's signing key.
    ///   - handle: The identity's handle.
    ///   - pds: The identity's Personal Data Server (PDS).
    public init(did: String, signingKey: String, handle: String, pds: String) {
        self.did = did
        self.signingKey = signingKey
        self.handle = handle
        self.pds = pds
    }
}

/// Describes the freshness of a cached DID document.
public enum CacheFreshness: Sendable, Equatable {

    /// The document is within its freshness lifetime.
    case fresh

    /// The document must be refreshed before it is returned by the resolver.
    case stale

    /// The document must not be returned and must be resolved again.
    case expired
}

/// A cached DID document and its freshness metadata.
public struct CacheResult: Sendable, Equatable {

    /// The decentralized identifier (DID) of the identity.
    public let did: String

    /// The DID document attached to the identity.
    public let didDocument: DIDDocument

    /// The date and time when the cache entry was updated.
    public let updatedAt: Date

    /// The freshness state of the cached document.
    public let freshness: CacheFreshness

    /// Determines whether the cache is stale.
    public var isStale: Bool {
        return freshness == .stale
    }

    /// Determines whether the cache has expired.
    public var isExpired: Bool {
        return freshness == .expired
    }

    /// Creates an instance of `CacheResult`.
    ///
    /// - Parameters:
    ///   - did: The decentralized identifier (DID).
    ///   - didDocument: The cached DID document.
    ///   - updatedAt: The date and time when the entry was stored.
    ///   - freshness: The freshness state of the entry.
    public init(
        did: String,
        didDocument: DIDDocument,
        updatedAt: Date,
        freshness: CacheFreshness
    ) {
        self.did = did
        self.didDocument = didDocument
        self.updatedAt = updatedAt
        self.freshness = freshness
    }
}

/// A protocol used to manage caches for decentralized identifiers (DIDs).
///
/// This protocol corresponds to `DidCache` in the official TypeScript `identity` package while using
/// Swift API naming and value semantics:
///
/// - ``store(_:for:)`` corresponds to `cacheDid(did, doc)`.
/// - ``entry(for:)`` corresponds to `checkCache(did)`.
/// - ``removeValue(for:)`` corresponds to `clearEntry(did)`.
/// - ``removeAll()`` corresponds to `clear()`.
///
/// TypeScript's cache-level `refreshCache` operation accepts a network-fetching closure. In Swift,
/// refresh orchestration belongs to ``DIDDocumentResolverProtocol/refreshCache(did:)`` so a cache
/// implementation only stores and classifies values.
public protocol DIDCache: Sendable {

    /// Stores a DID document.
    ///
    /// - Parameters:
    ///   - didDocument: The DID document.
    ///   - did: The decentralized identifier (DID) used as the cache key.
    mutating func store(_ didDocument: DIDDocument, for did: String) async throws

    /// Retrieves the cached entry for a DID.
    ///
    /// - Parameter did: The decentralized identifier (DID).
    /// - Returns: The cached entry, or `nil` when no entry exists.
    func entry(for did: String) async throws -> CacheResult?

    /// Removes the cached entry for a DID.
    ///
    /// - Parameter did: The decentralized identifier (DID) whose entry should be removed.
    mutating func removeValue(for did: String) async throws

    /// Removes every cached DID document.
    mutating func removeAll() async throws
}
