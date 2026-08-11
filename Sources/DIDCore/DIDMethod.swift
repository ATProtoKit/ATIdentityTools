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

    /// A collection of decentralized identifier (DID) methods supported for AT Protocol
    /// identity resolution.
    public static let atProtocolMethods: [DIDMethod] = [.plc, .web]

    /// A textual representation of the method name.
    public var description: String {
        return rawValue
    }

    /// Creates a validated decentralized identifier (DID) method name.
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
