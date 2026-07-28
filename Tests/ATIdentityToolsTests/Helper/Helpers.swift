//
//  Helpers.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2026-07-03.
//

import Foundation
import ATCryptography
import DIDCore
@testable import ATIdentityTools

public struct ResolverFixture {
    var resolver: DIDResolver
    let webServer: DIDWebFixtureServer
    let handle: String
    let pds: String
    let plcDID: String
    let webDID: String
    let didPLCDocument: DIDDocument
    let didWebDocument: DIDDocument
    let signingDIDKey: String
}

public struct DIDCacheFixture {
    let did: String
    var resolver: DIDResolver
}

public func makeResolverFixture() async throws -> ResolverFixture {
    let handle = "alice.test"
    let pds = "https://service.test"
    let signingKey = try K256Keypair.create()
    let signingDIDKey = try signingKey.did()
    let plcDid = "did:plc:\(testMakePLCSuffix())"
    let webPort = makeTestPort()
    let webDid = "did:web:localhost%3A\(webPort)"

    let plcDocument = try DIDDocument(
        id: DID(plcDid),
        alsoKnownAs: [requiredTestURL("at://\(handle)")],
        service: [
            DIDDocument.DIDService(
                id: DIDDocument.DIDService.DIDRelativeURI("#atproto_pds"),
                type: .single("AtprotoPersonalDataServer"),
                serviceEndpoint: .uri(requiredTestURL(pds))
            )
        ],
        verificationMethod: [
            .method(
                DIDDocument.DIDVerificationMethod(
                id: DIDDocument.DIDService.DIDRelativeURI("#atproto"),
                type: "Multikey",
                controller: .single(DID(plcDid)),
                multibasePublicKey: String(signingDIDKey.dropFirst("did:key:".count))
            )
            )
        ]
    )

    let webDocument = try DIDDocument(
        id: DID(webDid),
        alsoKnownAs: plcDocument.alsoKnownAs,
        service: plcDocument.service,
        verificationMethod: [
            .method(
                DIDDocument.DIDVerificationMethod(
                id: DIDDocument.DIDService.DIDRelativeURI("\(webDid)#atproto"),
                type: "Multikey",
                controller: .single(DID(webDid)),
                multibasePublicKey: String(signingDIDKey.dropFirst("did:key:".count))
            )
            )
        ]
    )

    let webDatabase = DIDWebFixtureStore.memory()
    let webServer = DIDWebFixtureServer.create(webDatabase, port: webPort)
    let transport = ResolverTestTransport()
    await webServer.put(webDocument)
    await transport.putPLCDocument(plcDocument)
    await transport.registerWebServer(webServer)

    var resolver = DIDResolver(
        options: DIDResolverOptions(
            timeout: 3,
            plcURL: URL(string: "http://plc.test"),
            didCache: nil
        ),
        networkTransport: transport
    )
    resolver.didCache = nil

    return ResolverFixture(
        resolver: resolver,
        webServer: webServer,
        handle: handle,
        pds: pds,
        plcDID: plcDid,
        webDID: webDid,
        didPLCDocument: plcDocument,
        didWebDocument: webDocument,
        signingDIDKey: signingDIDKey
    )
}

public func makeDIDCacheFixture(didCache: MemoryCache) async throws -> DIDCacheFixture {
    let handle = "alice.test"
    let pds = "https://bsky.social"
    let signingKey = try K256Keypair.create()
    let signingDIDKey = try signingKey.did()
    let did = "did:plc:\(testMakePLCSuffix())"
    let document = try DIDDocument(
        id: DID(did),
        alsoKnownAs: [requiredTestURL("at://\(handle)")],
        service: [
            DIDDocument.DIDService(
                id: DIDDocument.DIDService.DIDRelativeURI("#atproto_pds"),
                type: .single("AtprotoPersonalDataServer"),
                serviceEndpoint: .uri(requiredTestURL(pds))
            )
        ],
        verificationMethod: [
            .method(
                DIDDocument.DIDVerificationMethod(
                id: DIDDocument.DIDService.DIDRelativeURI("#atproto"),
                type: "Multikey",
                controller: .single(DID(did)),
                multibasePublicKey: String(signingDIDKey.dropFirst("did:key:".count))
            )
            )
        ]
    )

    let transport = ResolverTestTransport()
    await transport.putPLCDocument(document)

    let resolver = DIDResolver(
        options: DIDResolverOptions(
            timeout: 3,
            plcURL: URL(string: "http://plc.test"),
            didCache: didCache
        ),
        networkTransport: transport
    )

    return DIDCacheFixture(did: did, resolver: resolver)
}

private func testMakePLCSuffix() -> String {
    let alphabet = Array("abcdefghijklmnopqrstuvwxyz234567")
    let scalars = UUID().uuidString.unicodeScalars.filter { $0 != "-" }
    let mapped = scalars.prefix(24).map { alphabet[Int($0.value) % alphabet.count] }
    return String(mapped)
}

public func makeTestPort() -> Int {
    let raw = UUID().uuidString.replacingOccurrences(of: "-", with: "")
    let value = Int(raw.prefix(4), radix: 16) ?? 0
    return 20_000 + (value % 10_000)
}

public func requiredTestURL(_ value: String) throws -> URL {
    guard let url = URL(string: value) else {
        throw URLError(.badURL)
    }
    return url
}
