//
//  DIDVerificationMethod.swift
//  DIDCore
//
//  Created by Christopher Jr Riley on 2026-06-29.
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

        /// A public key represented as string-valued JSON Web Key members. Optional.
        public let jwkPublicKey: [String: String]?

        /// A multibase-encoded public key. Optional.
        public let multibasePublicKey: String?

        /// Creates a DID verification method.
        ///
        /// - Parameters:
        ///   - id: The absolute or document-relative verification method identifier.
        ///   - type: The verification material type.
        ///   - controller: One or more controllers for this verification method.
        ///   - jwkPublicKey: String-valued JSON Web Key members. Optional. Defaults to `nil`.
        ///   - multibasePublicKey: A multibase-encoded public key. Optional. Defaults to `nil`.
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

        public init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let value = try? container.decode(String.self) {
                self = .reference(try DIDService.DIDRelativeURI(value))
            } else {
                self = .method(try container.decode(DIDVerificationMethod.self))
            }
        }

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

        /// The inline verification method, if this entry contains one.
        internal var method: DIDVerificationMethod? {
            guard case .method(let method) = self else {
                return nil
            }
            return method
        }

        public init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let value = try? container.decode(String.self) {
                self = .reference(try DIDService.DIDRelativeURI(value))
            } else {
                self = .method(try container.decode(DIDVerificationMethod.self))
            }
        }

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
}
