//
//  DIDTests.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2026-07-27.
//

import Foundation
import Testing
@testable import DIDCore

@Suite
public struct `DIDs` {

    @Test
    public func `Constructs DIDs using registered and unregistered methods`() throws {
        let plc = try DID("did:plc:l3rouwludahu3ui3bt66mfvj")
        let example = try DID("did:example:alice:devices:phone")

        #expect(plc.method == .plc)
        #expect(plc.identifier == "l3rouwludahu3ui3bt66mfvj")
        #expect(example.method.rawValue == "example")
        #expect(example.identifier == "alice:devices:phone")
    }

    @Test
    public func `Encodes and decodes DIDs as strings`() throws {
        let did = try DID("did:example:alice")
        let encoded = try JSONEncoder().encode(did)
        let encodedString = try #require(String(data: encoded, encoding: .utf8))

        #expect(encodedString == "\"did:example:alice\"")
        #expect(try JSONDecoder().decode(DID.self, from: encoded) == did)
    }

    @Test
    public func `Separates general DID validity from AT Protocol policy`() throws {
        _ = try DID("did:example:alice")
        _ = try DID("did:web:example.com:path:to:resource")

        #expect(!DID.isValidForATProtocol("did:example:alice"))
        #expect(!DID.isValidForATProtocol("did:web:example.com:path:to:resource"))
        #expect(DID.isValidForATProtocol("did:web:example.com"))
        #expect(DID.isValidForATProtocol("did:plc:l3rouwludahu3ui3bt66mfvj"))
    }
}
