//
//  DIDProtocol.swift
//  DIDCore
//
//  Created by Christopher Jr Riley on 2025-05-03.
//

import Foundation

/// A protocol related to constructing and validating decentralized identifiers (DIDs).
public protocol DIDProtocol: Codable, Sendable, Equatable, CustomStringConvertible {

    /// The method name component of the decentralized identifier (DID).
    ///
    var method: DIDMethod { get }

    /// The method-specific identifier component.
    var identifier: String { get }

    /// The prefix of the decentralized identifier (DID).
    ///
    /// - Note: Only use `did` as the prefix.
    static var prefix: String { get }

    /// The maximum length of the decentralized identifier (DID).
    static var maxCount: Int { get }

    /// Validates the decentralized identifier (DID).
    ///
    /// - Parameter did: The decentralized identifier (DID) to validate.
    static func validate(did: String) throws
}

extension DIDProtocol {

    /// The complete decentralized identifier (DID) string.
    public var description: String {
        "\(Self.prefix):\(method):\(identifier)"
    }

    /// Validates the decentralized identifier (DID).
    ///
    /// - Parameter did: The decentralized identifier (DID) to validate.
    public static func validate(did: String) throws {
        guard did.count > 0 else {
            throw DIDValidatorError.emptyDID
        }

        guard did.count <= Self.maxCount else {
            throw DIDValidatorError.tooLong
        }

        guard let data = did.data(using: .utf8) else {
            throw DIDValidatorError.encodingFailed
        }

        // Check if the data size does not exceed 2 KB.
        guard data.count <= 2_048 else {
            throw DIDValidatorError.exceedsMaximumSize
        }

        guard did.hasPrefix(Self.prefix) else {
            throw DIDValidatorError.missingPrefix
        }

        guard did.hasPrefix(Self.prefix + ":") else {
            throw DIDValidatorError.missingColonAfterPrefix
        }

        // Split on ":", expecting ["did", "method", "identifier"]
        let components = did.split(separator: ":", maxSplits: 2, omittingEmptySubsequences: false)
        guard components.count >= 2 else {
            throw DIDValidatorError.missingColonAfterPrefix
        }

        let methodComponent = components[1]
        guard !methodComponent.isEmpty else {
            throw DIDValidatorError.emptyMethodName
        }

        let methodName = String(methodComponent)
        guard DIDMethod(rawValue: methodName) != nil else {
            throw DIDValidatorError.invalidMethodName(methodName: methodName)
        }

        guard components.count == 3, !components[2].isEmpty else {
            throw DIDValidatorError.emptyIdentifier
        }

        try Self.validate(didIdentifier: String(components[2]))
    }

    /// Validates the identifier portion of the decentralized identifier (DID).
    ///
    /// - Parameter didIdentifier: The identifier portion of the DID.
    ///
    /// - Throws: `DIDValidatorError` if there are disallowed characters, the percentage encoding is
    /// incorrect, or there's a trailing colon in the end.
    public static func validate(didIdentifier: String) throws {
        let allowedCharacters = CharacterSet(
            charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-:"
        )
        let scalars = Array(didIdentifier.unicodeScalars)
        var index = 0

        while index < scalars.count {
            let character = scalars[index]
            if character == "%" {
                guard index + 2 < scalars.count,
                      Self.isHexadecimalDigit(scalars[index + 1]),
                      Self.isHexadecimalDigit(scalars[index + 2]) else {
                    throw DIDValidatorError.invalidPercentEncoding(position: index)
                }
                index += 3
                continue
            } else if !allowedCharacters.contains(character) {
                throw DIDValidatorError.disallowedCharacter(position: index, character: Character(character))
            }
            index += 1
        }

        if didIdentifier.hasSuffix(":") {
            throw DIDValidatorError.trailingColonFoundInDID
        }
    }

    /// Determines whether the decentralized identifier (DID) is valid for the conforming type.
    ///
    /// - Parameter did: The DID as a string.
    /// - Returns: `true` if the DID is valid for the conforming type, or `false` if not.
    public static func isValid(_ did: String) -> Bool {
        return (try? Self.validate(did: did)) != nil
    }

    /// Determines whether a Unicode scalar is an ASCII hexadecimal digit.
    ///
    /// - Parameter scalar: The scalar to inspect.
    /// - Returns: `true` if the scalar is an ASCII hexadecimal digit, or `false` if not.
    private static func isHexadecimalDigit(_ scalar: UnicodeScalar) -> Bool {
        let value = scalar.value
        return (48...57).contains(value) ||
            (65...70).contains(value) ||
            (97...102).contains(value)
    }
}
