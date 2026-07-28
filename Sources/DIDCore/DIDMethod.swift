//
//  DIDMethod.swift
//  DIDCore
//
//  Created by Christopher Jr Riley on 2025-05-04.
//

import Foundation

/// The method-name component of a decentralized identifier (DID).
public struct DIDMethod: RawRepresentable, Codable, Sendable, Hashable, CustomStringConvertible {

    /// The raw method name.
    public let rawValue: String

    /// The `did:plc` method.
    public static let plc = DIDMethod(uncheckedRawValue: "plc")

    /// The `did:web` method.
    public static let web = DIDMethod(uncheckedRawValue: "web")

    /// A collection of DID methods supported for AT Protocol identity resolution.
    public static let atProtocolMethods: [DIDMethod] = [.plc, .web]

    /// A textual representation of the method name.
    public var description: String {
        return rawValue
    }

    /// Creates a validated DID method name.
    ///
    /// - Parameter rawValue: The lowercase ASCII method name.
    ///
    /// - Returns: A method when the value is nonempty and contains only lowercase ASCII letters or digits;
    /// otherwise, `nil`.
    public init?(rawValue: String) {
        guard !rawValue.isEmpty,
              rawValue.unicodeScalars.allSatisfy({ scalar in
                  let value = scalar.value
                  return (97...122).contains(value) || (48...57).contains(value)
              }) else {
            return nil
        }

        self.rawValue = rawValue
    }

    /// Decodes a DID method from its raw string.
    ///
    /// - Parameter decoder: The decoder that contains the method name.
    ///
    /// - Throws: A decoding error when the value is not a valid method name.
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let value = try container.decode(String.self)
        guard let method = DIDMethod(rawValue: value) else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Expected a valid DID method name"
            )
        }
        self = method
    }

    /// Encodes the DID method as its raw string.
    ///
    /// - Parameter encoder: The encoder that receives the method name.
    ///
    /// - Throws: An encoding error from the supplied encoder.
    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    /// Creates a method whose value has already been validated.
    ///
    /// - Parameter rawValue: A validated method name.
    private init(uncheckedRawValue rawValue: String) {
        self.rawValue = rawValue
    }
}
