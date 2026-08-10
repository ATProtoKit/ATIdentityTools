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
        let did = try await resolver.resolveDNS(for: "simple.test")

        #expect(did == "did:plc:abcdefghijklmnopqrstuvwx")
    }

    @Test
    public func `Handles a noisy DNS resolution`() async throws {
        let resolver = HandleResolver(dnsLookup: HandleResolverHelpers.dnsLookup, urlSession: .shared)
        let did = try await resolver.resolveDNS(for: "noisy.test")

        #expect(did == "did:plc:bcdefghijklmnopqrstuvwxy")
    }

    @Test
    public func `Handles a bad DNS resolution`() async throws {
        let resolver = HandleResolver(dnsLookup: HandleResolverHelpers.dnsLookup, urlSession: .shared)
        let did = try await resolver.resolveDNS(for: "bad.test")

        #expect(did == nil)
    }

    @Test
    public func `Throws on multiple DIDs under same domain`() async throws {
        let resolver = HandleResolver(dnsLookup: HandleResolverHelpers.dnsLookup, urlSession: .shared)
        await #expect(throws: HandleResolverError.self) {
            _ = try await resolver.resolveDNS(for: "multi.test")
        }
    }
}
