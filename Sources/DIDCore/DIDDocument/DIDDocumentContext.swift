//
//  DIDDocumentContext.swift
//  DIDCore
//

import Foundation

extension DIDDocument {

    /// Represents the `@context` field in a DID document.
    public enum Context: Codable, Equatable, Sendable {

        /// A single JSON-LD context URL.
        case string(String)

        /// An ordered list of JSON-LD context URLs.
        case array([String])

        /// Decodes and validates a DID document context.
        ///
        /// - Parameter decoder: The decoder that contains the context value.
        ///
        /// - Throws: `DecodingError` when the required DID Core context is missing or misplaced.
        public init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let string = try? container.decode(String.self) {
                guard string == "https://www.w3.org/ns/did/v1" else {
                    throw DecodingError.dataCorruptedError(
                        in: container,
                        debugDescription: "@context must be https://www.w3.org/ns/did/v1"
                    )
                }
                self = .string(string)
                return
            }

            let values = try container.decode([String].self)
            guard values.first == "https://www.w3.org/ns/did/v1" else {
                throw DecodingError.dataCorruptedError(
                    in: container,
                    debugDescription: "First element of @context must be https://www.w3.org/ns/did/v1"
                )
            }
            self = .array(values)
        }

        /// Encodes the context as a string or ordered array.
        ///
        /// - Parameter encoder: The encoder that receives the context.
        ///
        /// - Throws: An encoding error from the supplied encoder.
        public func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            switch self {
                case .string(let string):
                    try container.encode(string)
                case .array(let values):
                    try container.encode(values)
            }
        }
    }
}
