//
//  DID.swift
//  DIDCore
//
//  Created by Christopher Jr Riley on 2025-05-02.
//

import Foundation

/// A representation of a decentralized identifier (DID).
///
/// This structure both constructs and validates the DID.
///
/// - SeeAlso: The [DID Syntax](https://www.w3.org/TR/did-core/#did-syntax) specifications from the W3C.
public struct DID: DIDProtocol {

    /// The method name component of the decentralized identifier (DID).
    ///
    /// Currently, the AT Protocol "blesses" `plc` and `web`.
    public let method: DIDMethod

    /// The method-specific identifier component.
    public let identifier: String

    /// The complete decentralized identifier (DID) string.
    public var description: String {
        return "\(DID.prefix):\(method.rawValue):\(self.identifier)"
    }

    /// The prefix of the decentralized identifier (DID).
    public static let prefix = "did"

    /// The maximum length of the decentralized identifier (DID).
    public static let maxCount = 2_048

    /// Initializes a `DID` object by passing the raw string.
    ///
    /// - Parameter didString: The raw decentralized identifier (DID) string.
    public init(_ didString: String) throws {
        let components = didString.split(separator: ":", maxSplits: 2, omittingEmptySubsequences: false)
        guard components.count == 3,
              components[0] == Substring(DID.prefix),
              !components[1].isEmpty,
              !components[2].isEmpty else {
            throw DIDValidatorError.invalidDID
        }

        let methodString = String(components[1])
        guard let method = DIDMethod(rawValue: methodString) else {
            throw DIDValidatorError.invalidMethodName(methodName: methodString)
        }

        try Self.validate(did: didString)
        self.method = method
        self.identifier = String(components[2])
    }

    /// Decodes a DID from its string representation.
    ///
    /// - Parameter decoder: The decoder that contains the DID string.
    ///
    /// - Throws: A decoding or DID validation error.
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self = try DID(container.decode(String.self))
    }

    /// Encodes the DID as its string representation.
    ///
    /// - Parameter encoder: The encoder that receives the DID string.
    ///
    /// - Throws: An encoding error from the supplied encoder.
    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }

    /// Determines whether a decentralized identifier (DID) is supported by AT Protocol identity resolution.
    ///
    /// - Parameter did: The DID to inspect.
    /// - Returns: `true` when the DID is a valid `did:plc` or AT Protocol-compatible `did:web` value.
    public static func isValidForATProtocol(_ did: String) -> Bool {
        if did.hasPrefix("did:plc:") {
            return DIDPLCIdentifier.isValid(did)
        }
        if did.hasPrefix("did:web:") {
            return DIDWebIdentifier.isValidForATProtocol(did)
        }
        return false
    }

    /// Checks whether the given string value is a valid AT Protocol audience identifier.
    ///
    /// An audience identifier with respect to an AT Protocol-specific decentralized identifier must have
    /// the form:
    /// - A valid AT Protocol-specific DID (`did:plc` or `did:web`),
    /// - Followed by a single `#` character,
    /// - Followed by a RFC 3986-validated URI fragment.
    ///
    /// Examples of valid AT Protocol audiences:
    /// - `did:plc:l3rouwludahu3ui3bt66mfvj#session`
    /// - `did:web:example.com#key1`
    ///
    /// Examples of invalid values:
    /// - `did:web:example.com` (Fragment is missing.)
    /// - `not-a-did#fragment` (Not an AT Protocol-specific DID.)
    /// - `did:plc:abc123#frag#extra` (More than one `#` was detected.)
    ///
    /// - Parameter value: The string value to check.
    /// - Returns: `true` if the string is valid, or `false` if not.
    public static func isATProtoAudience(value: String) -> Bool {
        return DIDReferenceValidator.isValidATProtocolAbsolute(value)
    }
}
