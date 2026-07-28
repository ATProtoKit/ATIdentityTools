//
//  DIDCacheTests.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-21.
//

import Foundation
import Testing
import DIDCore
@testable import ATIdentityTools

@Suite(.serialized)
public struct `DID Cache` {

    @Test
    public func `Caches DIDs on lookup`() async throws {
        let fixture = try await makeDIDCacheFixture(didCache: MemoryCache())
        var resolver = fixture.resolver

        let resolved = try await resolver.resolve(did: fixture.did)
        let cache = try #require(resolver.didCache as? MemoryCache)
        let cached = try await cache.entry(for: fixture.did)

        #expect(resolved.id.description == fixture.did)
        #expect(cached?.did == fixture.did)
        #expect(cached?.didDocument.id == resolved.id)
    }

    @Test
    public func `Clears cache and repopulates`() async throws {
        let fixture = try await makeDIDCacheFixture(didCache: MemoryCache())
        var resolver = fixture.resolver

        _ = try await resolver.resolve(did: fixture.did)

        var cache = try #require(resolver.didCache as? MemoryCache)
        try await cache.removeAll()
        resolver.didCache = cache

        _ = try await resolver.resolve(did: fixture.did)

        let repopulatedCache = try #require(resolver.didCache as? MemoryCache)
        let cached = try await repopulatedCache.entry(for: fixture.did)

        #expect(cached?.did == fixture.did)
        #expect(cached?.didDocument.id.description == fixture.did)
    }

    @Test
    public func `Accurately reports stale DIDs & refreshes the cache`() async throws {
        let fixture = try await makeDIDCacheFixture(didCache: MemoryCache(staleTTL: 0.001))
        var resolver = fixture.resolver

        let document = try await resolver.resolve(did: fixture.did)

        var cache = try #require(resolver.didCache as? MemoryCache)
        let staleDocument = try DIDDocument(
            id: DID("did:example:alice"),
            alsoKnownAs: document.alsoKnownAs,
            service: document.service,
            verificationMethod: document.verificationMethod
        )
        try await cache.store(staleDocument, for: fixture.did)
        resolver.didCache = cache

        try await Task.sleep(nanoseconds: 5_000_000)

        let staleCache = try #require(resolver.didCache as? MemoryCache)
        let cached = try await staleCache.entry(for: fixture.did)
        #expect(cached?.isStale == true)
        #expect(cached?.didDocument.id.description == "did:example:alice")

        let refreshedGet = try await resolver.resolve(did: fixture.did)
        #expect(refreshedGet.id.description == fixture.did)

        let refreshedCache = try #require(resolver.didCache as? MemoryCache)
        let updatedCache = try await refreshedCache.entry(for: fixture.did)
        #expect(updatedCache?.didDocument.id.description == fixture.did)

        let updatedGet = try await resolver.resolve(did: fixture.did)
        #expect(updatedGet.id.description == fixture.did)
    }

    @Test
    public func `Does not return expired DIDs & refreshes the cache`() async throws {
        let fixture = try await makeDIDCacheFixture(
            didCache: MemoryCache(staleTTL: 0, maxTTL: 0.001)
        )
        var resolver = fixture.resolver

        let document = try await resolver.resolve(did: fixture.did)

        var cache = try #require(resolver.didCache as? MemoryCache)
        let expiredDocument = try DIDDocument(
            id: DID("did:example:alice"),
            alsoKnownAs: document.alsoKnownAs,
            service: document.service,
            verificationMethod: document.verificationMethod
        )
        try await cache.store(expiredDocument, for: fixture.did)
        resolver.didCache = cache

        try await Task.sleep(nanoseconds: 5_000_000)

        let refreshed = try await resolver.resolve(did: fixture.did)
        #expect(refreshed.id.description == fixture.did)
    }

}
