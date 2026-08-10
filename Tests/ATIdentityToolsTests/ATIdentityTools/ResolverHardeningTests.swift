//
//  ResolverHardeningTests.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2026-07-27.
//

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import DIDCore
import Testing
@testable import ATIdentityTools

@Suite
public struct `Resolver Hardening` {
    private static let firstDID = "did:plc:abcdefghijklmnopqrstuvwx"
    private static let secondDID = "did:plc:bcdefghijklmnopqrstuvwxy"

    @Test
    public func `Normalizes and validates handles`() throws {
        #expect(try HandleResolver.normalize(handle: "  ALICE.Example.COM\n") == "alice.example.com")
        #expect(throws: HandleResolverError.self) {
            _ = try HandleResolver.normalize(handle: "localhost")
        }
        #expect(throws: HandleResolverError.self) {
            _ = try HandleResolver.normalize(handle: "-alice.example.com")
        }
    }

    @Test
    public func `Accepts duplicate DNS answers and rejects conflicts`() async throws {
        let resolver = HandleResolver(
            dnsLookup: { _, _, _ in
                return [
                    "unrelated=value",
                    "did=\(Self.firstDID)",
                    " did=\(Self.firstDID) "
                ]
            },
            urlSession: .shared
        )

        #expect(try await resolver.resolveDNS(for: "alice.example.com") == Self.firstDID)

        let conflictingResolver = HandleResolver(
            dnsLookup: { _, _, _ in
                return ["did=\(Self.firstDID)", "did=\(Self.secondDID)"]
            },
            urlSession: .shared
        )
        await #expect(throws: HandleResolverError.self) {
            _ = try await conflictingResolver.resolveDNS(for: "alice.example.com")
        }
    }

    @Test
    public func `Validates HTTPS status and body`() async throws {
        let transport = StubNetworkTransport()
        await transport.register(
            url: "https://alice.example.com/.well-known/atproto-did",
            body: Data(" \n\(Self.firstDID)\n".utf8)
        )
        let resolver = HandleResolver(
            dnsLookup: { _, _, _ in return [] },
            dnsAddressLookup: { _, _ in return [] },
            networkTransport: transport
        )
        #expect(try await resolver.resolveHTTP(for: "ALICE.EXAMPLE.COM") == Self.firstDID)

        await transport.register(
            url: "https://alice.example.com/.well-known/atproto-did",
            statusCode: 404,
            body: Data()
        )
        #expect(try await resolver.resolveHTTP(for: "alice.example.com") == nil)

        await transport.register(
            url: "https://alice.example.com/.well-known/atproto-did",
            body: Data("\(Self.firstDID)\nextra".utf8)
        )
        #expect(try await resolver.resolveHTTP(for: "alice.example.com") == nil)
    }

    @Test
    public func `Deliberately prefers DNS when HTTPS conflicts`() async throws {
        let transport = StubNetworkTransport()
        await transport.register(
            url: "https://alice.example.com/.well-known/atproto-did",
            body: Data(Self.secondDID.utf8)
        )
        let resolver = HandleResolver(
            dnsLookup: { _, _, _ in return ["did=\(Self.firstDID)"] },
            dnsAddressLookup: { _, _ in return [] },
            networkTransport: transport
        )

        #expect(try await resolver.resolve(handle: "alice.example.com") == Self.firstDID)
        #expect(await transport.requests().isEmpty)
    }

    @Test
    public func `Stores resolved backup nameserver addresses`() async throws {
        let resolver = HandleResolver(
            options: HandleResolverOptions(backupNameservers: ["resolver.example"]),
            dnsLookup: { _, _, _ in return [] },
            dnsAddressLookup: { name, _ in
                #expect(name == "resolver.example")
                return ["192.0.2.53"]
            },
            networkTransport: StubNetworkTransport()
        )

        #expect(try await resolver.getBackupNameserverIPs() == ["192.0.2.53"])
        #expect(await resolver.backupNameserverIPs == ["192.0.2.53"])
    }

    @Test
    public func `Timeout uses seconds`() async {
        let start = Date()
        await #expect(throws: TimeoutError.self) {
            _ = try await DIDUtilities.timed(seconds: 1) {
                try await Task.sleep(nanoseconds: 5_000_000_000)
                return true
            }
        }
        #expect(Date().timeIntervalSince(start) >= 0.8)
    }

    @Test
    public func `Rejects malformed DIDs without indexing crashes`() async throws {
        let resolver = DIDResolver()
        let malformed = [
            "",
            "did",
            "did:",
            "did:plc",
            "did:web",
            "did::value",
            "did:unknown:value",
            "did:plc:",
            "did:web:",
            "did:web::example.com"
        ]

        for did in malformed {
            await #expect(throws: Error.self) {
                _ = try await resolver.resolveRawDIDDocument(did: did)
            }
        }
    }

    @Test
    public func `Resolves supported did:web forms and rejects paths`() async throws {
        let transport = StubNetworkTransport()
        let rootDID = "did:web:example.com"
        let localDID = "did:web:localhost%3A8080"
        await transport.register(
            url: "https://example.com/.well-known/did.json",
            body: Data("{\"id\":\"\(rootDID)\"}".utf8)
        )
        await transport.register(
            url: "http://localhost:8080/.well-known/did.json",
            body: Data("{\"id\":\"\(localDID)\"}".utf8)
        )
        let resolver = DIDWebResolver(timeout: 3, networkTransport: transport)

        #expect(try await resolver.resolveRawDIDDocument(did: rootDID).contains(rootDID))
        #expect(try await resolver.resolveRawDIDDocument(did: localDID).contains(localDID))
        await #expect(throws: ATIdentityToolsError.self) {
            _ = try await resolver.resolveRawDIDDocument(did: "did:web:example.com:user:alice")
        }
    }
}
