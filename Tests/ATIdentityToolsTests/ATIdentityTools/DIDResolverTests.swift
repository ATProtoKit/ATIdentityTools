//
//  DIDResolver.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-21.
//

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import Testing
@testable import ATIdentityTools

@Suite(.serialized)
public struct `DID Resolver` {

    @Test
    public func `Creates the DID on did:web & did:plc`() async throws {
        let fixture = try await makeResolverFixture()
        var resolver = fixture.resolver

        let webDocument = await fixture.webServer.getById(fixture.webDID)
        let plcDocument = try await resolver.resolve(did: fixture.plcDID)

        #expect(webDocument?.id.description == fixture.webDID)
        #expect(plcDocument.id.description == fixture.plcDID)
    }

    @Test
    public func `Resolve valid DID:web`() async throws {
        let fixture = try await makeResolverFixture()
        var resolver = fixture.resolver

        let resolved = try await resolver.resolve(did: fixture.webDID)

        #expect(resolved.id == fixture.didWebDocument.id)
        #expect(resolved.alsoKnownAs == fixture.didWebDocument.alsoKnownAs)
        #expect(resolved.service?.map { $0.serviceEndpoint } == fixture.didWebDocument.service?.map { $0.serviceEndpoint })
    }

    @Test
    public func `Resolve valid atpData from did:web`() async throws {
        let fixture = try await makeResolverFixture()
        var resolver = fixture.resolver

        let atpData = try await resolver.resolveATProtocolData(for: fixture.webDID)

        #expect(atpData.did == fixture.webDID)
        #expect(atpData.handle == fixture.handle)
        #expect(atpData.pds == fixture.pds)
        #expect(atpData.signingKey == fixture.signingDIDKey)
    }

    @Test
    public func `Throws on malformed did:webs`() async throws {
        let fixture = try await makeResolverFixture()
        var resolver = fixture.resolver

        await #expect(throws: Error.self) {
            _ = try await resolver.resolve(did: "did:web:asdf")
        }
        await #expect(throws: Error.self) {
            _ = try await resolver.resolve(did: "did:web:")
        }
        await #expect(throws: Error.self) {
            _ = try await resolver.resolve(did: "")
        }
    }

    @Test
    public func `Throws on did:web with path components`() async throws {
        let fixture = try await makeResolverFixture()
        var resolver = fixture.resolver

        await #expect(throws: Error.self) {
            _ = try await resolver.resolve(did: "did:web:example.com:u:bob")
        }
    }

    @Test
    public func `Resolve valid did:plc`() async throws {
        let fixture = try await makeResolverFixture()
        var resolver = fixture.resolver

        let resolved = try await resolver.resolve(did: fixture.plcDID)

        #expect(resolved.id == fixture.didPLCDocument.id)
        #expect(resolved.alsoKnownAs == fixture.didPLCDocument.alsoKnownAs)
        #expect(resolved.service?.map { $0.serviceEndpoint } == fixture.didPLCDocument.service?.map { $0.serviceEndpoint })
    }

    @Test
    public func `Resolve valid atpData from did:plc`() async throws {
        let fixture = try await makeResolverFixture()
        var resolver = fixture.resolver

        let atpData = try await resolver.resolveATProtocolData(for: fixture.plcDID)

        #expect(atpData.did == fixture.plcDID)
        #expect(atpData.handle == fixture.handle)
        #expect(atpData.pds == fixture.pds)
        #expect(atpData.signingKey == fixture.signingDIDKey)
    }

    @Test
    public func `Throws on malformed did:plc`() async throws {
        let fixture = try await makeResolverFixture()
        var resolver = fixture.resolver

        await #expect(throws: Error.self) {
            _ = try await resolver.resolve(did: "did:plc:asdf")
        }
        await #expect(throws: Error.self) {
            _ = try await resolver.resolve(did: "did:plc")
        }
    }

}
