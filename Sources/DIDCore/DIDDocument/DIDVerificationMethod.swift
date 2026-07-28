//
//  DIDVerificationMethod.swift
//  DIDCore
//

import Foundation

extension DIDDocument {

    /// A verification method defined inside a DID document.
    public struct DIDVerificationMethod: Codable, Equatable, Sendable {

        /// The absolute or document-relative verification method identifier.
        public let id: DIDService.DIDRelativeURI

        /// The verification material type.
        public let type: String

        /// One or more controllers for this verification method.
        public let controller: DIDController

        /// Optional. A public key represented as string-valued JSON Web Key members.
        public let jwkPublicKey: [String: String]?

        /// Optional. A multibase-encoded public key.
        public let multibasePublicKey: String?

        /// Creates a DID verification method.
        ///
        /// - Parameters:
        ///   - id: The absolute or document-relative verification method identifier.
        ///   - type: The verification material type.
        ///   - controller: One or more controllers for this verification method.
        ///   - jwkPublicKey: Optional. String-valued JSON Web Key members. Defaults to `nil`.
        ///   - multibasePublicKey: Optional. A multibase-encoded public key. Defaults to `nil`.
        public init(
            id: DIDService.DIDRelativeURI,
            type: String,
            controller: DIDController,
            jwkPublicKey: [String: String]? = nil,
            multibasePublicKey: String? = nil
        ) {
            self.id = id
            self.type = type
            self.controller = controller
            self.jwkPublicKey = jwkPublicKey
            self.multibasePublicKey = multibasePublicKey
        }

        /// Maps Swift property names to DID verification method JSON keys.
        private enum CodingKeys: String, CodingKey {
            case id
            case type
            case controller
            case jwkPublicKey = "publicKeyJwk"
            case multibasePublicKey = "publicKeyMultibase"
        }
    }

    /// Represents an authentication relationship.
    public enum DIDAuthentication: Codable, Equatable, Sendable {

        /// A reference to a verification method.
        case reference(DIDService.DIDRelativeURI)

        /// An inline verification method.
        case method(DIDVerificationMethod)

        /// Decodes a reference or inline verification method.
        ///
        /// - Parameter decoder: The decoder that contains the authentication relationship.
        ///
        /// - Throws: A decoding or DID-relative URI validation error.
        public init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let value = try? container.decode(String.self) {
                self = .reference(try DIDService.DIDRelativeURI(value))
            } else {
                self = .method(try container.decode(DIDVerificationMethod.self))
            }
        }

        /// Encodes the authentication relationship.
        ///
        /// - Parameter encoder: The encoder that receives the relationship.
        ///
        /// - Throws: An encoding error from the supplied encoder.
        public func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            switch self {
                case .reference(let reference):
                    try container.encode(reference.description)
                case .method(let method):
                    try container.encode(method)
            }
        }
    }

    /// Represents an entry in the `verificationMethod` collection.
    public enum DIDVerificationMethodOrReference: Codable, Equatable, Sendable {

        /// A reference to a verification method.
        case reference(DIDService.DIDRelativeURI)

        /// An inline verification method.
        case method(DIDVerificationMethod)

        /// Decodes a reference or inline verification method.
        ///
        /// - Parameter decoder: The decoder that contains the verification method entry.
        ///
        /// - Throws: A decoding or DID-relative URI validation error.
        public init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let value = try? container.decode(String.self) {
                self = .reference(try DIDService.DIDRelativeURI(value))
            } else {
                self = .method(try container.decode(DIDVerificationMethod.self))
            }
        }

        /// Encodes the verification method entry.
        ///
        /// - Parameter encoder: The encoder that receives the entry.
        ///
        /// - Throws: An encoding error from the supplied encoder.
        public func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            switch self {
                case .reference(let reference):
                    try container.encode(reference.description)
                case .method(let method):
                    try container.encode(method)
            }
        }

        /// The inline verification method, when this entry contains one.
        internal var method: DIDVerificationMethod? {
            guard case .method(let method) = self else {
                return nil
            }
            return method
        }
    }
}
