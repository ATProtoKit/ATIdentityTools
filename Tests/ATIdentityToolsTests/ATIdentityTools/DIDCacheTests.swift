//
//  DIDCacheTests.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-21.
//

import Foundation
import Testing
import ATCommonWeb
@testable import ATIdentityTools

@Suite(.serialized)
public struct `DID Cache` {

    @Test
    public func `Caches DIDs on lookup`() async throws {
        let fixture = try await makeDIDCacheFixture(didCache: MemoryCache())
        var resolver = fixture.resolver

        let resolved = try await resolver.resolve(did: fixture.did)
        let cache = try #require(resolver.didCache as? MemoryCache)
        let cached = try await cache.checkCache(from: fixture.did)

        #expect(resolved.id == fixture.did)
        #expect(cached?.did == fixture.did)
        #expect(cached?.didDocument.id == resolved.id)
    }

    @Test
    public func `Clears cache and repopulates`() async throws {
        let fixture = try await makeDIDCacheFixture(didCache: MemoryCache())
        var resolver = fixture.resolver

        _ = try await resolver.resolve(did: fixture.did)

        var cache = try #require(resolver.didCache as? MemoryCache)
        try await cache.clearAll()
        resolver.didCache = cache

        _ = try await resolver.resolve(did: fixture.did)

        let repopulatedCache = try #require(resolver.didCache as? MemoryCache)
        let cached = try await repopulatedCache.checkCache(from: fixture.did)

        #expect(cached?.did == fixture.did)
        #expect(cached?.didDocument.id == fixture.did)
    }

    @Test
    public func `Accurately reports stale DIDs & refreshes the cache`() async throws {
        let fixture = try await makeDIDCacheFixture(didCache: MemoryCache(staleTTL: 1))
        var resolver = fixture.resolver

        let document = try await resolver.resolve(did: fixture.did)

        var cache = try #require(resolver.didCache as? MemoryCache)
        let staleDocument = DIDDocument(
            id: "did:example:alice",
            alsoKnownAs: document.alsoKnownAs,
            verificationMethod: document.verificationMethod,
            service: document.service
        )
        try await cache.cacheDID(fixture.did, didDocument: staleDocument, previousCache: nil)
        resolver.didCache = cache

        try await Task.sleep(nanoseconds: 5_000_000)

        let staleCache = try #require(resolver.didCache as? MemoryCache)
        let cached = try await staleCache.checkCache(from: fixture.did)
        #expect(cached?.isStale == true)
        #expect(cached?.didDocument.id == "did:example:alice")

        let staleGet = try await resolver.resolve(did: fixture.did)
        #expect(staleGet.id == "did:example:alice")

        let refreshedCache = try #require(resolver.didCache as? MemoryCache)
        let updatedCache = try await refreshedCache.checkCache(from: fixture.did)
        #expect(updatedCache?.didDocument.id == fixture.did)

        let updatedGet = try await resolver.resolve(did: fixture.did)
        #expect(updatedGet.id == fixture.did)
    }

    @Test
    public func `Does not return expired DIDs & refreshes the cache`() async throws {
        let fixture = try await makeDIDCacheFixture(didCache: MemoryCache(staleTTL: 0, maxTTL: 1))
        var resolver = fixture.resolver

        let document = try await resolver.resolve(did: fixture.did)

        var cache = try #require(resolver.didCache as? MemoryCache)
        let expiredDocument = DIDDocument(
            id: "did:example:alice",
            alsoKnownAs: document.alsoKnownAs,
            verificationMethod: document.verificationMethod,
            service: document.service
        )
        try await cache.cacheDID(fixture.did, didDocument: expiredDocument, previousCache: nil)
        resolver.didCache = cache

        try await Task.sleep(nanoseconds: 5_000_000)

        let refreshed = try await resolver.resolve(did: fixture.did)
        #expect(refreshed.id == fixture.did)
    }

}
