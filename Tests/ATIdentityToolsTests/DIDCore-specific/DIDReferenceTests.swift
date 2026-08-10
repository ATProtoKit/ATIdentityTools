//
//  DIDReferenceTests.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2026-07-27.
//

import Testing
@testable import DIDCore

@Suite
public struct `DID References` {

    @Test
    public func `Accepts well-formed AT Protocol absolute references`() {
        #expect(
            DIDReferenceValidator.isValidATProtocolAbsolute(
                "did:plc:l3rouwludahu3ui3bt66mfvj#atproto"
            )
        )
        #expect(DIDReferenceValidator.isValidATProtocolAbsolute("did:web:example.com#service_id"))
        #expect(DIDReferenceValidator.isValidATProtocolAbsolute("did:web:example.com#atproto_label"))
    }

    @Test
    public func `Rejects malformed AT Protocol absolute references`() {
        let invalid = [
            "did:plc:l3rouwludahu3ui3bt66mfvj",
            "did:web:example.com",
            "#atproto",
            "",
            "did:plc:l3rouwludahu3ui3bt66mfvj#",
            "did:plc:l3rouwludahu3ui3bt66mfvj##foo",
            "did:plc:l3rouwludahu3ui3bt66mfvj#a#b",
            "did:foo:bar#baz"
        ]

        for value in invalid {
            #expect(!DIDReferenceValidator.isValidATProtocolAbsolute(value))
        }
    }

    @Test
    public func `Validates relative references`() {
        #expect(DIDReferenceValidator.isValidRelative("#atproto"))
        #expect(DIDReferenceValidator.isValidRelative("#atproto_label"))
        #expect(DIDReferenceValidator.isValidRelative("#a"))
        #expect(DIDReferenceValidator.isValidRelative("#atproto", fragment: "atproto"))
        #expect(!DIDReferenceValidator.isValidRelative("#atproto_label", fragment: "atproto"))
    }

    @Test
    public func `Rejects malformed relative references`() {
        let invalid = [
            "did:plc:l3rouwludahu3ui3bt66mfvj#atproto",
            "atproto",
            "",
            "#",
            "#a#b"
        ]

        for value in invalid {
            #expect(!DIDReferenceValidator.isValidRelative(value))
        }
    }
}
