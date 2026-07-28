//
//  DIDTestDIDs.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2026-07-03.
//

public enum DIDPLCTestDIDs {
    public static var valid: [String] {
        return [
            "did:plc:l3rouwludahu3ui3bt66mfvj",
            "did:plc:aaaaaaaaaaaaaaaaaaaaaaaa",
            "did:plc:zzzzzzzzzzzzzzzzzzzzzzzz"
        ]
    }

    public static var invalid: [(String, String)] {
        return [
            ("did:plc:l3rouwludahu3ui3bt66mfv0", "Disallowed character '0' in DID at identifier position 31."),
            ("did:plc:l3rouwludahu3ui3bt66mfv1", "Disallowed character '1' in DID at identifier position 31."),
            ("did:plc:l3rouwludahu3ui3bt66mfv9", "Disallowed character '9' in DID at identifier position 31."),
            ("did:plc:l3rouwludahu3ui3bt66mfv", "DID is too short. did:plc DIDs must have the exact size of 32 characters."),
            ("did:plc:l3rouwludahu3ui3bt66mfvja", "did:plc is too long. There's a maximum limit of 32 characters."),
            ("did:plc:example.com:", "tooShort"),
            ("did:plc:exam%3Aple.com%3A8080", "DID is too short. did:plc DIDs must have the exact size of 32 characters."),
            ("did::l3rouwludahu3ui3bt66mfvj", "DID method name must not be empty."),
            ("did:plc:foo.com", "DID is too short. did:plc DIDs must have the exact size of 32 characters."),
            ("", "DID is empty."),
            ("random-string", "DID requires 'did' prefix."),
            ("did plc", "Missing colon after the 'did' prefix."),
            ("lorem ipsum dolor sit", "DID requires 'did' prefix.")
        ]
    }
}

public enum DIDWebTestDIDs {
    public static var valid: [String: String] {
        return [
            "did:web:example.com": "https://example.com/",
            "did:web:sub.example.com": "https://sub.example.com/",
            "did:web:example.com%3A8080": "https://example.com:8080/",
            "did:web:example.com:path:to:resource": "https://example.com/path/to/resource",
            "did:web:example.com%3A8080:path:to:resource": "https://example.com:8080/path/to/resource",
            "did:web:xn--b48h.com%3A8080:path:to:resource":
                "https://xn--b48h.com:8080/path/to/resource",
            "did:web:localhost%3A8080": "http://localhost:8080/"
        ]
    }

    public static var invalid: [(String, String)] {
        return [
            ("did:web:", "DID identifier must not be empty."),
            ("did:web:foo@example.com", "Disallowed character '@' in DID at identifier position 3."),
            ("did:web::example.com", "Method segment cannot start or end with a colon."),
            ("did:web:example.com:", "Method segment cannot start or end with a colon."),
            ("did:web:exam%3Aple.com%3A8080", "Invalid URL: exam%3Aple.com%3A8080"),
            ("", "DID is empty."),
            ("random-string", "DID requires 'did' prefix."),
            ("did web", "Missing colon after the 'did' prefix."),
            ("lorem ipsum dolor sit", "DID requires 'did' prefix.")
        ]
    }
}
