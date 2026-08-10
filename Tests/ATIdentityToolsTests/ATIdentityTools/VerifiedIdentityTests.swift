//
//  VerifiedIdentityTests.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2026-07-27.
//

import Foundation
import DIDCore
import Testing
@testable import ATIdentityTools

@Suite
public struct `Verified Identity` {
    private static let handle = "alice.example.com"
    private static let otherHandle = "mallory.example.com"
    private static let plcDID = "did:plc:abcdefghijklmnopqrstuvwx"
    private static let webDID = "did:web:localhost%3A23456"
    private static let signingKey = "zQ3shXjHeiBuRCKmM36cuYnm7YEMzhGnCmCyW92sRJ9pribSF"

    @Test
    public func `Verifies PLC identity and normalizes handle`() async throws {
        let document = try Self.makeDocument(did: Self.plcDID)
        var resolver = await Self.makeResolver(did: Self.plcDID, document: document)

        let identity = try await resolver.resolveVerifiedIdentity(
            handle: " ALICE.EXAMPLE.COM "
        )

        #expect(identity.handle == Self.handle)
        #expect(identity.did == Self.plcDID)
        #expect(identity.pds.absoluteString == "https://pds.example.com")
    }

    @Test
    public func `Verifies did:web identity`() async throws {
        let document = try Self.makeDocument(did: Self.webDID)
        var resolver = await Self.makeResolver(did: Self.webDID, document: document)

        let identity = try await resolver.resolveVerifiedIdentity(handle: Self.handle)

        #expect(identity.did == Self.webDID)
        #expect(identity.pds.host == "pds.example.com")
    }

    @Test
    public func `Rejects mismatched reverse handle claim`() async throws {
        let document = try Self.makeDocument(
            did: Self.plcDID,
            claims: ["at://\(Self.otherHandle)"]
        )
        var resolver = await Self.makeResolver(did: Self.plcDID, document: document)

        await #expect(throws: VerifiedIdentityError.self) {
            _ = try await resolver.resolveVerifiedIdentity(handle: Self.handle)
        }
    }

    @Test
    public func `Rejects missing and malformed handle claims`() async throws {
        let claims: [[String]?] = [
            nil,
            [],
            ["https://alice.example.com"],
            ["at://ALICE.EXAMPLE.COM"],
            ["at://alice.example.com/path"],
            ["at://alice.example.com?query=value"],
            ["at://alice.example.com#fragment"]
        ]

        for claim in claims {
            let document = try Self.makeDocument(did: Self.plcDID, claims: claim)
            var resolver = await Self.makeResolver(did: Self.plcDID, document: document)
            await #expect(throws: VerifiedIdentityError.self) {
                _ = try await resolver.resolveVerifiedIdentity(handle: Self.handle)
            }
        }
    }

    @Test
    public func `Rejects mismatched document identifier`() async throws {
        let document = try Self.makeDocument(did: Self.webDID)
        var resolver = await Self.makeResolver(did: Self.plcDID, document: document)

        await #expect(throws: ATIdentityToolsError.self) {
            _ = try await resolver.resolveVerifiedIdentity(handle: Self.handle)
        }
    }

    @Test
    public func `Rejects missing and malformed signing keys`() async throws {
        let missing = try DIDDocument(
            id: DID(Self.plcDID),
            alsoKnownAs: [requiredTestURL("at://\(Self.handle)")],
            service: Self.makeDocument(did: Self.plcDID).service,
            verificationMethod: nil
        )
        let wrongController = try Self.makeDocument(
            did: Self.plcDID,
            signingController: Self.webDID
        )
        let malformedKey = try Self.makeDocument(
            did: Self.plcDID,
            signingKey: "not-multibase"
        )

        for document in [missing, wrongController, malformedKey] {
            var resolver = await Self.makeResolver(did: Self.plcDID, document: document)
            await #expect(throws: VerifiedIdentityError.self) {
                _ = try await resolver.resolveVerifiedIdentity(handle: Self.handle)
            }
        }
    }

    @Test
    public func `Rejects missing and malformed PDS services`() async throws {
        let missing = try Self.makeDocument(did: Self.plcDID, pds: nil)
        let wrongID = try Self.makeDocument(
            did: Self.plcDID,
            pds: "https://pds.example.com",
            pdsID: "#other"
        )
        let wrongType = try Self.makeDocument(
            did: Self.plcDID,
            pds: "https://pds.example.com",
            pdsType: "OtherService"
        )

        for document in [missing, wrongID, wrongType] {
            var resolver = await Self.makeResolver(did: Self.plcDID, document: document)
            await #expect(throws: VerifiedIdentityError.self) {
                _ = try await resolver.resolveVerifiedIdentity(handle: Self.handle)
            }
        }
    }

    @Test
    public func `Rejects unsafe PDS URLs`() async throws {
        let unsafeURLs = [
            "http://pds.example.com",
            "https://pds.example.com/path",
            "https://user:password@pds.example.com",
            "https://pds.example.com?query=value",
            "https://pds.example.com#fragment",
            "https:///missing-host"
        ]

        for pds in unsafeURLs {
            let document = try Self.makeDocument(did: Self.plcDID, pds: pds)
            var resolver = await Self.makeResolver(did: Self.plcDID, document: document)
            await #expect(throws: VerifiedIdentityError.self) {
                _ = try await resolver.resolveVerifiedIdentity(handle: Self.handle)
            }
        }
    }

    private static func makeDocument(
        did: String,
        claims: [String]? = ["at://alice.example.com"],
        signingController: String? = nil,
        signingKey: String = `Verified Identity`.signingKey,
        pds: String? = "https://pds.example.com",
        pdsID: String = "#atproto_pds",
        pdsType: String = "AtprotoPersonalDataServer"
    ) throws -> DIDDocument {
        let services = try pds.map {
            [
                DIDDocument.DIDService(
                    id: try DIDDocument.DIDService.DIDRelativeURI(pdsID),
                    type: .single(pdsType),
                    serviceEndpoint: .uri(try requiredTestURL($0))
                )
            ]
        }
        return try DIDDocument(
            id: DID(did),
            alsoKnownAs: claims?.map(requiredTestURL),
            service: services,
            verificationMethod: [
                .method(
                    DIDDocument.DIDVerificationMethod(
                    id: try DIDDocument.DIDService.DIDRelativeURI("#atproto"),
                    type: "Multikey",
                    controller: .single(try DID(signingController ?? did)),
                    multibasePublicKey: signingKey
                    )
                )
            ]
        )
    }

    private static func makeResolver(
        did: String,
        document: DIDDocument
    ) async -> IdentityResolver {
        let transport = ResolverTestTransport()
        await transport.putPLCDocument(document, for: did)

        if did.hasPrefix("did:web:") {
            let store = DIDWebFixtureStore.memory()
            let server = DIDWebFixtureServer.create(store, port: 23_456)
            await server.put(document)
            await transport.registerWebServer(server)
        }

        let handleResolver = HandleResolver(
            dnsLookup: { _, _, _ in return ["did=\(did)"] },
            dnsAddressLookup: { _, _ in return [] },
            networkTransport: transport
        )
        let didResolver = DIDResolver(
            options: DIDResolverOptions(
                timeout: 3,
                plcURL: URL(string: "http://plc.test")
            ),
            networkTransport: transport
        )
        return IdentityResolver(
            handleResolver: handleResolver,
            didResolver: didResolver
        )
    }
}
