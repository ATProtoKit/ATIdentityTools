//
//  DIDWebTests.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-05.
//

import Testing
@testable import DIDCore

@Suite
public struct `did:web` {

    @Suite
    public struct `Identify did:web DIDs` {

        @Test(arguments: DIDWebTestDIDs.valid)
        public func `Identify all valid did:web DIDs`(did: String, entry: String) {
            let isValid = DIDWebIdentifier.isDIDWeb(did)
            #expect(isValid == true, "DID \(did) should be valid.")
        }

        @Test(arguments: DIDWebTestDIDs.invalid)
        public func `Identify all invalid did:web DIDs`(invalidDID: String, didValidationError: String) {
            let isValid = DIDWebIdentifier.isDIDWeb(invalidDID)
            #expect(isValid == false, "DID \(invalidDID) shouldn't be valid.")
        }
    }

    @Suite
    public struct `Validate did:web DIDs` {

        @Test(arguments: DIDWebTestDIDs.valid)
        public func `Validates the valid did:web DIDs`(did: String, url: String) throws {
            #expect(throws: Never.self, "DID \(did) should be valid and convert to \(url).", performing: {
                try DIDWebIdentifier.validate(did: did)
            })

            let components = did.split(separator: ":", maxSplits: 2, omittingEmptySubsequences: false)
            #expect(components.count == 3)

            if let identifier = components.last {
                let convertedURL = try DIDWebIdentifier.convertDIDWebToURL(identifier: String(identifier))
                #expect(convertedURL.absoluteString == url)
                let convertedDID = DIDWebIdentifier.convertURLToDIDWeb(url: convertedURL)
                #expect(convertedDID == did)
            }
        }

        @Test(arguments: DIDWebTestDIDs.invalid)
        public func `Invalidates invalid did:web DIDs`(invalidDID: String, didValidationError: String) throws {
            do {
                try DIDWebIdentifier.validate(did: invalidDID)
                Issue.record("did:web \(invalidDID) should not be valid: \(didValidationError)")
            } catch let error as DIDValidatorError {
                #expect(error.description == didValidationError)
            } catch {
                Issue.record("Unexpected error while validating \(invalidDID): \(error)")
            }
        }
    }
}
