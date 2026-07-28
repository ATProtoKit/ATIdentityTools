//
//  DIDPLCIdentifier.swift
//  DIDCore
//
//  Created by Christopher Jr Riley on 2025-05-03.
//

import Foundation

/// A representation of a `did:plc` decentralized identifier (DID).
public struct DIDPLCIdentifier: DIDProtocol {

    /// The prefix of the decentralized identifier (DID).
    ///
    /// This can only be `.plc`.
    public private(set) var method: DIDMethod = .plc

    /// The method-specific identifier component.
    public var identifier: String

    /// The prefix of the decentralized identifier (DID).
    ///
    /// This can only be `did`.
    public static let prefix: String = "did"

    /// The exact number of characters in a complete `did:plc` value.
    public static let maxCount: Int = 32

    /// Initializes a `DID` object by passing the raw string.
    ///
    /// - Parameter didString: The raw decentralized identifier (DID) string.
    public init(_ didString: String) throws {
        try DIDPLCIdentifier.validate(did: didString)

        let components = didString.split(separator: ":", maxSplits: 2, omittingEmptySubsequences: false)

        let methodString = String(components[1])
        guard self.method.rawValue == methodString else {
            throw DIDValidatorError.unexpectedMethod(
                expected: self.method.rawValue,
                actual: methodString
            )
        }

        self.identifier = String(components[2])
    }

    /// Decodes a `did:plc` identifier from its string representation.
    ///
    /// - Parameter decoder: The decoder that contains the DID string.
    ///
    /// - Throws: A decoding or `did:plc` validation error.
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self = try DIDPLCIdentifier(container.decode(String.self))
    }

    /// Encodes the `did:plc` identifier as its string representation.
    ///
    /// - Parameter encoder: The encoder that receives the DID string.
    ///
    /// - Throws: An encoding error from the supplied encoder.
    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }

    /// Validates a `did:plc` decentralized identifier (DID).
    ///
    /// - Parameter did: The `did:plc` value to validate.
    ///
    /// - Throws: A `DIDValidatorError` describing the malformed component.
    public static func validate(did: String) throws {
        guard did.count > 0 else {
            throw DIDValidatorError.emptyDID
        }

        guard did.hasPrefix(DIDPLCIdentifier.prefix) else {
            throw DIDValidatorError.missingPrefix
        }

        guard did.hasPrefix("\(DIDPLCIdentifier.prefix):") else {
            throw DIDValidatorError.missingColonAfterPrefix
        }

        let components = did.split(separator: ":", maxSplits: 2, omittingEmptySubsequences: false)
        guard components.count >= 2 else {
            throw DIDValidatorError.missingColonAfterPrefix
        }

        guard components.count == 3, !components[2].isEmpty else {
            throw DIDValidatorError.emptyIdentifier
        }

        let methodComponent = components[1]
        guard !methodComponent.isEmpty else {
            throw DIDValidatorError.emptyMethodName
        }

        let methodString = String(methodComponent)
        guard DIDMethod.plc.rawValue == methodString else {
            throw DIDValidatorError.unexpectedMethod(
                expected: DIDMethod.plc.rawValue,
                actual: methodString
            )
        }

        // Now validate length
        guard did.count == DIDPLCIdentifier.maxCount else {
            if did.count < DIDPLCIdentifier.maxCount {
                throw DIDValidatorError.tooShort
            } else {
                throw DIDValidatorError.tooLongForDIDPLC
            }
        }

        guard let data = did.data(using: .utf8) else {
            throw DIDValidatorError.encodingFailed
        }

        // Check if the data size does not exceed 2 KB.
        guard data.count <= 2_048 else {
            throw DIDValidatorError.exceedsMaximumSize
        }

        try DIDPLCIdentifier.validate(didIdentifier: String(components[2]))
    }

    /// Validates the method-specific identifier of a `did:plc` value.
    ///
    /// - Parameter didIdentifier: The method-specific identifier to validate.
    ///
    /// - Throws: A `DIDValidatorError` when a character is not part of the PLC base32 alphabet.
    private static func validate(didIdentifier: String) throws {
        let allowedCharacters = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz234567")

        for (index, character) in didIdentifier.unicodeScalars.enumerated() {
            guard allowedCharacters.contains(character) else {
                // "did" + ":" + "plc" + ":" + identifier
                let finalIndex = 3 + 1 + 3 + 1 + index
                throw DIDValidatorError.disallowedCharacter(position: finalIndex, character: Character(character))
            }
        }

        if didIdentifier.hasSuffix(":") {
            throw DIDValidatorError.trailingColonFoundInDID
        }
    }
}
