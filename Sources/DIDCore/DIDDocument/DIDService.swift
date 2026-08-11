//
//  DIDService.swift
//  DIDCore
//
//  Created by Christopher Jr Riley on 2026-06-29.
//

import Foundation

extension DIDDocument {

    /// Represents a service entry in a DID document.
    public struct DIDService: Codable, Equatable, Sendable {

        /// The absolute or document-relative service identifier.
        public let id: DIDRelativeURI

        /// One or more service types.
        public let type: DIDServiceType

        /// The endpoint value for the service.
        public let serviceEndpoint: DIDServiceEndpoint

        /// Creates an instance of `DIDService`.
        ///
        /// - Parameters:
        ///   - id: The absolute or document-relative service identifier.
        ///   - type: One or more service types.
        ///   - serviceEndpoint: The endpoint value for the service.
        public init(id: DIDRelativeURI, type: DIDServiceType, serviceEndpoint: DIDServiceEndpoint) {
            self.id = id
            self.type = type
            self.serviceEndpoint = serviceEndpoint
        }

        /// Represents an absolute decentralized identifier (DID)-related URI or a relative fragment.
        public enum DIDRelativeURI: CustomStringConvertible, Codable, Equatable, Sendable {

            /// A fully qualified RFC 3986 URI containing a fragment.
            case absolute(URL)

            /// A relative fragment reference, such as `#key-1`.
            case fragment(String)

            /// Creates a DID-relative URI.
            ///
            /// - Parameter value: The URI or fragment string.
            ///
            /// - Throws: `DIDValidatorError.invalidDIDRelativeURI` when the value is malformed.
            public init(_ value: String) throws {
                if value.hasPrefix("#") {
                    guard value.count > 1,
                          !value.dropFirst().contains("#"),
                          URIFragmentValidator.isValidFragment(value, startingAt: 1) else {
                        throw DIDValidatorError.invalidDIDRelativeURI(did: value)
                    }
                    self = .fragment(value)
                    return
                }

                guard let url = URL(string: value),
                      url.scheme != nil,
                      let fragment = url.fragment,
                      !fragment.isEmpty,
                      URIFragmentValidator.isValidFragment(fragment) else {
                    throw DIDValidatorError.invalidDIDRelativeURI(did: value)
                }
                self = .absolute(url)
            }

            /// Decodes a decentralized identifier (DID)-relative URI from a string.
            ///
            /// - Parameter decoder: The decoder that contains the string.
            ///
            /// - Throws: A decoding or DID-relative URI validation error.
            public init(from decoder: Decoder) throws {
                let container = try decoder.singleValueContainer()
                self = try DIDRelativeURI(container.decode(String.self))
            }

            /// Encodes the URI as a string.
            ///
            /// - Parameter encoder: The encoder that receives the URI.
            ///
            /// - Throws: An encoding error from the supplied encoder.
            public func encode(to encoder: Encoder) throws {
                var container = encoder.singleValueContainer()
                try container.encode(description)
            }

            /// The URI or fragment string.
            public var description: String {
                switch self {
                    case .absolute(let url):
                        return url.absoluteString
                    case .fragment(let fragment):
                        return fragment
                }
            }
        }

        /// Represents one or more service type names.
        public enum DIDServiceType: Codable, Equatable, Sendable {

            /// One service type.
            case single(String)

            /// Multiple service types.
            case multiple([String])

            public init(from decoder: Decoder) throws {
                let container = try decoder.singleValueContainer()
                if let single = try? container.decode(String.self) {
                    self = .single(single)
                    return
                }
                if let multiple = try? container.decode([String].self) {
                    self = .multiple(multiple)
                    return
                }
                throw DecodingError.typeMismatch(
                    DIDServiceType.self,
                    DecodingError.Context(
                        codingPath: decoder.codingPath,
                        debugDescription: "Expected a string or an array of strings"
                    )
                )
            }

            public func encode(to encoder: Encoder) throws {
                var container = encoder.singleValueContainer()
                switch self {
                    case .single(let value):
                        try container.encode(value)
                    case .multiple(let values):
                        try container.encode(values)
                }
            }

            /// Determines whether this value contains a service type.
            ///
            /// - Parameter value: The service type to locate.
            /// - Returns: `true` if the service type is present, or `false` if it is not.
            public func contains(_ value: String) -> Bool {
                switch self {
                    case .single(let type):
                        return type == value
                    case .multiple(let types):
                        return types.contains(value)
                }
            }
        }

        /// Represents a service endpoint URI, map, or nonempty set.
        public enum DIDServiceEndpoint: Codable, Equatable, Sendable {

            /// A single RFC 3986 URI.
            case uri(URL)

            /// A key-value map containing URI values.
            case map([String: URL])

            /// A nonempty collection of URI or map values.
            indirect case set([DIDServiceEndpoint])

            public init(from decoder: Decoder) throws {
                let container = try decoder.singleValueContainer()
                if let string = try? container.decode(String.self),
                   let url = URL(string: string),
                   url.scheme != nil {
                    self = .uri(url)
                    return
                }
                if let map = try? container.decode([String: String].self) {
                    var urls: [String: URL] = [:]
                    for (key, value) in map {
                        guard let url = URL(string: value), url.scheme != nil else {
                            throw DecodingError.dataCorruptedError(
                                in: container,
                                debugDescription: "Value for key '\(key)' is not a valid URI."
                            )
                        }
                        urls[key] = url
                    }
                    self = .map(urls)
                    return
                }
                if let values = try? container.decode([DIDServiceEndpoint].self), !values.isEmpty {
                    self = .set(values)
                    return
                }
                throw DecodingError.typeMismatch(
                    DIDServiceEndpoint.self,
                    DecodingError.Context(
                        codingPath: decoder.codingPath,
                        debugDescription: "Expected a URI string, URI map, or nonempty array of either"
                    )
                )
            }

            public func encode(to encoder: Encoder) throws {
                var container = encoder.singleValueContainer()
                switch self {
                    case .uri(let url):
                        try container.encode(url.absoluteString)
                    case .map(let values):
                        try container.encode(values.mapValues(\.absoluteString))
                    case .set(let values):
                        try container.encode(values)
                }
            }
        }
    }
}
