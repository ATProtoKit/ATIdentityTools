//
//  DIDDocumentContext.swift
//  DIDCore
//
//  Created by Christopher Jr Riley on 2026-06-29.
//

import Foundation

extension DIDDocument {

    /// Represents the `@context` field in a DID document.
    public enum Context: Codable, Equatable, Sendable {

        /// A single JSON-LD context URL.
        case string(String)

        /// An ordered list of JSON-LD context URLs.
        case array([String])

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
