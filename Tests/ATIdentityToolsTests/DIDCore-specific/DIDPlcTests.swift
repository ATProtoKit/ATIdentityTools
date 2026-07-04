//
//  DIDPlcTests.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-05.
//

import Testing
@testable import DIDCore

@Suite
public struct `did:plc` {

    @Suite
    public struct `Identify did:plc DID` {

        @Test(arguments: DIDPLCTestDIDs.valid)
        public func `Identify all valid did:plc DIDs`(did: String) throws {
            #expect(throws: Never.self, "DID \(did) should be valid.", performing: {
                try DIDPLCIdentifier(did)
            })
        }

        @Test(arguments: DIDPLCTestDIDs.invalid)
        public func `Identify all invalid did:plc DIDs`(invalidDID: String, didValidationError: String) throws {
            #expect(throws: DIDValidatorError.self, "did:plc \(invalidDID) should not be valid: \(didValidationError)", performing: {
                try DIDPLCIdentifier(invalidDID)
            })
        }
    }

    @Suite
    public struct `Validate did:plc DIDs` {

        @Test(arguments: DIDPLCTestDIDs.valid)
        public func `Validates the valid did:plc DIDs`(did: String) throws {
            #expect(throws: Never.self, "DID \(did) should be valid.", performing: {
                try DIDPLCIdentifier.validate(did: did)
            })
        }

        @Test(arguments: DIDPLCTestDIDs.invalid)
        public func `Invalidate invalid did:plc DIDs`(invalidDID: String, didValidationError: String) throws {
            #expect(throws: DIDValidatorError.self, "did:plc \(invalidDID) should not be valid: \(didValidationError)", performing: {
                try DIDPLCIdentifier.validate(did: invalidDID)
            })
        }
    }
}
