//
//  DIDWebIdentifier.swift
//  DIDCore
//
//  Created by Christopher Jr Riley on 2025-05-03.
//

import Foundation

/// A representation of a `did:web` decentralized identifier (DID).
public struct DIDWebIdentifier: DIDProtocol {

    /// The prefix of the decentralized identifier (DID).
    ///
    /// This can only be `.web`.
    public private(set) var method: DIDMethod = .web

    /// The method-specific identifier component.
    public var identifier: String

    /// The prefix of the decentralized identifier (DID).
    ///
    /// This can only be `did`.
    public static let prefix: String = "did"

    /// The maximum length of the decentralized identifier (DID).
    public static let maxCount: Int = 2_048

    /// Initializes a `DID` object by passing the raw string.
    ///
    /// - Parameter didString: The raw decentralized identifier (DID) string.
    public init(_ didString: String) throws {
        try DIDWebIdentifier.validate(did: didString)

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

    /// Decodes a `did:web` identifier from its string representation.
    ///
    /// - Parameter decoder: The decoder that contains the DID string.
    ///
    /// - Throws: A decoding or `did:web` validation error.
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self = try DIDWebIdentifier(container.decode(String.self))
    }

    /// Encodes the `did:web` identifier as its string representation.
    ///
    /// - Parameter encoder: The encoder that receives the DID string.
    ///
    /// - Throws: An encoding error from the supplied encoder.
    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(description)
    }

    /// Validates the `did:web` decentralized identifier (DID).
    ///
    /// - Parameter did: The `did:web` decentralized identifier (DID) to validate.
    ///
    /// - Throws: `DIDValidatorError` if the DID is empty, malformed, uses another method, exceeds
    /// length limits, contains an invalid method-specific identifier, or uses an unsupported `did:web`
    /// URL form.
    public static func validate(did: String) throws {
        guard did.count > 0 else {
            throw DIDValidatorError.emptyDID
        }

        guard did.hasPrefix(DID.prefix) else {
            throw DIDValidatorError.missingPrefix
        }

        guard did.hasPrefix("\(DIDWebIdentifier.prefix):") else {
            throw DIDValidatorError.missingColonAfterPrefix
        }

        let components = did.split(separator: ":", maxSplits: 2, omittingEmptySubsequences: false)
        guard components.count >= 2 else {
            throw DIDValidatorError.missingColonAfterPrefix
        }

        guard components.count == 3 else {
            throw DIDValidatorError.invalidDID
        }

        let identifier = String(components[2])
        guard !identifier.isEmpty else {
            throw DIDValidatorError.emptyIdentifier
        }

        guard !identifier.hasPrefix(":"), !identifier.hasSuffix(":") else {
            throw DIDValidatorError.methodSegmentStartsOrEndsWithColon
        }

        let methodComponent = components[1]
        guard !methodComponent.isEmpty else {
            throw DIDValidatorError.emptyMethodName
        }

        let methodString = String(methodComponent)
        guard DIDMethod.web.rawValue == methodString else {
            throw DIDValidatorError.unexpectedMethod(
                expected: DIDMethod.web.rawValue,
                actual: methodString
            )
        }

        guard did.count <= DID.maxCount else {
            throw DIDValidatorError.tooLong
        }

        guard let data = did.data(using: .utf8) else {
            throw DIDValidatorError.encodingFailed
        }

        // Check if the data size does not exceed 2 KB.
        guard data.count <= 2_048 else {
            throw DIDValidatorError.exceedsMaximumSize
        }

        try Self.validate(didIdentifier: identifier)

        _ = try Self.convertDIDWebToURL(identifier: identifier)
    }

    /// Converts the identifier portion of a `did:web` to a URL.
    ///
    /// - Parameter identifier: The identifier portion of the decentralized identifier (DID).
    /// - Returns: A URL representation of the `did:web` identifier.
    ///
    /// - Throws: `DIDValidatorError` if the identifier cannot be represented as a valid URL or uses a
    /// non-localhost port number.
    public static func convertDIDWebToURL(identifier: String) throws -> URL {
        let identifierParts = identifier.split(
            separator: ":",
            omittingEmptySubsequences: false
        )
        guard let encodedHost = identifierParts.first, !encodedHost.isEmpty else {
            throw DIDValidatorError.invalidURL(url: identifier)
        }
        let decodedHost = String(encodedHost)
            .replacingOccurrences(of: "%3A", with: ":")
            .replacingOccurrences(of: "%3a", with: ":")
        let pathComponents = identifierParts.dropFirst().map(String.init)

        let isLocalhost = decodedHost == "localhost" || decodedHost.hasPrefix("localhost:")
        let scheme = isLocalhost ? "http" : "https"
        let path = pathComponents.isEmpty ? "/" : "/\(pathComponents.joined(separator: "/"))"

        guard var urlComponents = URLComponents(string: "\(scheme)://\(decodedHost)") else {
            throw DIDValidatorError.invalidURL(url: identifier)
        }

        guard let host = urlComponents.host, !host.isEmpty else {
            throw DIDValidatorError.invalidURL(url: identifier)
        }

        urlComponents.path = path

        guard let newURL = urlComponents.url else {
            throw DIDValidatorError.invalidURL(url: urlComponents.url?.absoluteString ?? "Unknown URL")
        }

        return newURL
    }

    /// Converts a URL to a `did:web` decentralized identifier (DID) as a `String` object.
    ///
    /// - Parameter url: The URL to convert.
    /// - Returns: A `String` representation of a `did:web` DID.
    public static func convertURLToDIDWeb(url: URL) -> String {
        guard let host = url.host else {
            return "did:web:"
        }

        let encodedPort = url.port.map { "%3A\($0)" } ?? ""
        let path = url.path == "/" ? "" : url.path.replacingOccurrences(of: "/", with: ":")
        return "did:web:\(host)\(encodedPort)\(path)"
    }

    /// Determines if the string is a `did:web` decentralized identifier (DID).
    ///
    /// - Parameter did: The decentralized identifier (DID) to convert.
    /// - Returns: `true` if it is a `did:web` DID, or `false` if it's not (or an incompatible DID).
    public static func isDIDWeb(_ did: String) -> Bool {
        return Self.isValid(did)
    }

    /// Determines whether a string is a `did:web` value permitted for AT Protocol identity resolution.
    ///
    /// The general `did:web` method supports path components and remote ports. AT Protocol identity
    /// resolution narrows that syntax to a host without a path or remote port, while still permitting a
    /// port for `localhost`.
    ///
    /// - Parameter did: The decentralized identifier (DID) to inspect.
    /// - Returns: `true` when the DID is a supported AT Protocol `did:web` value.
    public static func isValidForATProtocol(_ did: String) -> Bool {
        guard Self.isValid(did) else {
            return false
        }

        let components = did.split(separator: ":", maxSplits: 2, omittingEmptySubsequences: false)
        let identifier = String(components[2])
        guard !identifier.contains(":") else {
            return false
        }

        let decodedIdentifier = identifier
            .replacingOccurrences(of: "%3A", with: ":")
            .replacingOccurrences(of: "%3a", with: ":")
        let isLocalhost = decodedIdentifier == "localhost" || decodedIdentifier.hasPrefix("localhost:")
        let hasEncodedPort = identifier.localizedCaseInsensitiveContains("%3A")
        return isLocalhost || !hasEncodedPort
    }
}
