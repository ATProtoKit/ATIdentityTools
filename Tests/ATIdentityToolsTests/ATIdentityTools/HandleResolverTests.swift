//
//  HandleResolverTests.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-05.
//

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Testing
@testable import ATIdentityTools

@Suite(.serialized)
public struct `Handle Resolver` {
    @Test
    public func `Handles a simple DNS resolution`() async throws {
        let resolver = HandleResolver(dnsLookup: HandleResolverHelpers.dnsLookup, urlSession: .shared)
        let did = try await resolver.resolveDNS(with: "simple.test")

        #expect(did == "did:example:simpleDid")
    }

    @Test
    public func `Handles a noisy DNS resolution`() async throws {
        let resolver = HandleResolver(dnsLookup: HandleResolverHelpers.dnsLookup, urlSession: .shared)
        let did = try await resolver.resolveDNS(with: "noisy.test")

        #expect(did == "did:example:noisyDid")
    }

    @Test
    public func `Handles a bad DNS resolution`() async throws {
        let resolver = HandleResolver(dnsLookup: HandleResolverHelpers.dnsLookup, urlSession: .shared)
        let did = try await resolver.resolveDNS(with: "bad.test")

        #expect(did == nil)
    }

    @Test
    public func `Throws on multiple DIDs under same domain`() async throws {
        let resolver = HandleResolver(dnsLookup: HandleResolverHelpers.dnsLookup, urlSession: .shared)
        let did = try await resolver.resolveDNS(with: "multi.test")

        #expect(did == nil)
    }
}
