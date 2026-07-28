//
//  MemoryCache.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-24.
//

import Foundation
import DIDCore

/// An in-memory cache for storing and retrieving DID Documents with automatic staleness and
/// expiration handling.
public struct MemoryCache: DIDCache {

    /// The number of seconds a cached entry remains fresh.
    ///
    /// "TTL" stands for "time to live."
    public let staleTTL: TimeInterval

    /// The maximum number of seconds a cached entry may be used before it expires.
    ///
    /// "TTL" stands for "time to live."
    public let maxTTL: TimeInterval

    /// The cached values, keyed by DID.
    public private(set) var cache: [String: CacheValue] = [:]

    /// Initializes an instance of `MemoryCache`.
    ///
    /// - Parameters:
    ///   - staleTTL: The number of seconds an entry remains fresh. Defaults to `3_600`.
    ///   - maxTTL: The maximum number of seconds an entry may be used. Defaults to `86_400`.
    public init(staleTTL: TimeInterval = 3_600, maxTTL: TimeInterval = 86_400) {
        self.staleTTL = staleTTL
        self.maxTTL = maxTTL
    }

    /// Stores a DID document with the current update time.
    ///
    /// - Parameters:
    ///   - didDocument: The DID document to store.
    ///   - did: The decentralized identifier (DID) used as the cache key.
    public mutating func store(_ didDocument: DIDDocument, for did: String) async throws {
        cache[did] = CacheValue(didDocument: didDocument, updatedAt: Date())
    }

    /// Retrieves a cached DID document and calculates its current freshness.
    ///
    /// - Parameter did: The decentralized identifier (DID) cache key.
    /// - Returns: Optional. The cached result, or `nil` when no entry exists.
    public func entry(for did: String) async throws -> CacheResult? {
        guard let cacheValue = cache[did] else {
            return nil
        }

        let now = Date()
        let freshness: CacheFreshness
        if now > cacheValue.updatedAt.addingTimeInterval(maxTTL) {
            freshness = .expired
        } else if now > cacheValue.updatedAt.addingTimeInterval(staleTTL) {
            freshness = .stale
        } else {
            freshness = .fresh
        }

        return CacheResult(
            did: did,
            didDocument: cacheValue.didDocument,
            updatedAt: cacheValue.updatedAt,
            freshness: freshness
        )
    }

    /// Removes one cached DID document.
    ///
    /// - Parameter did: The decentralized identifier (DID) cache key to remove.
    public mutating func removeValue(for did: String) async throws {
        cache.removeValue(forKey: did)
    }

    /// Removes all of the entries in the cache.
    public mutating func removeAll() async throws {
        cache.removeAll()
    }

    /// A cached value, containing some important information of a DID Document.
    public struct CacheValue: Sendable, Equatable {

        /// The DID Document of the cached value.
        public let didDocument: DIDDocument

        /// The date and time the cache was updated.
        public let updatedAt: Date

        /// Creates a cached value.
        ///
        /// - Parameters:
        ///   - didDocument: The cached DID document.
        ///   - updatedAt: The date and time when the value was stored.
        public init(didDocument: DIDDocument, updatedAt: Date) {
            self.didDocument = didDocument
            self.updatedAt = updatedAt
        }
    }
}
