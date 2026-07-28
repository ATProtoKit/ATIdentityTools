//
//  DIDDocumentController.swift
//  DIDCore
//

import Foundation

extension DIDDocument {

    /// Represents either one controller DID or multiple controller DIDs.
    public enum DIDController: CustomStringConvertible, Codable, Equatable, Sendable {

        /// A single controller.
        case single(DID)

        /// Multiple controllers.
        case multiple([DID])

        /// A textual representation of the controller value.
        public var description: String {
            switch self {
                case .single(let did):
                    return did.description
                case .multiple(let dids):
                    return dids.map(\.description).joined(separator: ", ")
            }
        }

        /// Creates a controller from raw DID strings.
        ///
        /// - Parameter input: One or more raw DID strings.
        /// - Returns: A single or multiple controller value.
        ///
        /// - Throws: `DIDValidatorError.invalidDID` for an empty collection, or a DID validation error.
        public static func parse(_ input: [String]) throws -> DIDController {
            switch input.count {
                case 0:
                    throw DIDValidatorError.invalidDID
                case 1:
                    return .single(try DID(input[0]))
                default:
                    return .multiple(try input.map { value in
                        return try DID(value)
                    })
            }
        }

        /// Decodes a controller from one DID or an array of DIDs.
        ///
        /// - Parameter decoder: The decoder that contains the controller.
        ///
        /// - Throws: A decoding or DID validation error.
        public init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let single = try? container.decode(String.self) {
                self = .single(try DID(single))
                return
            }
            if let multiple = try? container.decode([String].self) {
                self = .multiple(try multiple.map(DID.init))
                return
            }
            throw DecodingError.typeMismatch(
                DIDController.self,
                DecodingError.Context(
                    codingPath: decoder.codingPath,
                    debugDescription: "Expected a single DID string or an array of DID strings"
                )
            )
        }

        /// Encodes one DID as a string or multiple DIDs as an array.
        ///
        /// - Parameter encoder: The encoder that receives the controller.
        ///
        /// - Throws: An encoding error from the supplied encoder.
        public func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            switch self {
                case .single(let did):
                    try container.encode(did.description)
                case .multiple(let dids):
                    try container.encode(dids.map(\.description))
            }
        }

        /// Determines whether this controller contains a DID.
        ///
        /// - Parameter did: The DID to locate.
        /// - Returns: `true` when the controller contains the DID.
        public func contains(_ did: DID) -> Bool {
            switch self {
                case .single(let controller):
                    return controller == did
                case .multiple(let controllers):
                    return controllers.contains(did)
            }
        }
    }
}
