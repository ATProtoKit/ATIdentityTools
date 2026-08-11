//
//  DIDDocumentValidation.swift
//  DIDCore
//
//  Created by Christopher Jr Riley on 2026-06-29.
//

import Foundation

extension DIDDocument {

    /// The verification method types supported by AT Protocol identities.
    public static let atProtocolVerificationMethodTypes: Set<String> = [
        "EcdsaSecp256r1VerificationKey2019",
        "EcdsaSecp256k1VerificationKey2019",
        "Multikey"
    ]

    /// The first valid AT Protocol handle claimed by the document.
    public var atProtocolHandle: String? {
        return alsoKnownAs?.first(where: Self.isValidATProtocolAlias)?.host
    }

    /// The AT Protocol signing verification method, when present and valid.
    public var atProtocolVerificationMethod: DIDVerificationMethod? {
        return verificationMethod?
            .compactMap(\.method)
            .first(where: { method in
                return Self.matchesIdentifier(
                    documentID: id,
                    fragment: "atproto",
                    candidate: method.id
                ) &&
                    Self.atProtocolVerificationMethodTypes.contains(method.type) &&
                    method.controller.contains(id) &&
                    method.multibasePublicKey?.hasPrefix("z") == true
            })
    }

    /// The AT Protocol Personal Data Server (PDS) service, when present and valid.
    public var atProtocolPDSService: DIDService? {
        return service?.first(where: { service in
            return Self.matchesIdentifier(
                documentID: id,
                fragment: "atproto_pds",
                candidate: service.id
            ) &&
                service.type.contains("AtprotoPersonalDataServer") &&
                service.serviceEndpoint.url != nil
        })
    }

    /// Validates W3C compliance rules enforced by this package.
    ///
    /// - Throws: `DIDDocumentValidatorError.duplicateServiceID` when multiple services resolve to the
    /// same identifier.
    public func validateW3CCompliance() throws {
        guard let services = service else {
            return
        }

        var seen = Set<String>()
        for service in services {
            let identifier = Self.absoluteIdentifier(documentID: id, relativeURI: service.id)
            guard seen.insert(identifier).inserted else {
                throw DIDDocumentValidatorError.duplicateServiceID(serviceID: identifier)
            }
        }
    }

    /// Validates the AT Protocol identity data in the DID document.
    ///
    /// - Throws: `DIDDocumentValidatorError` when the handle, signing key, or Personal Data Server (PDS) is
    /// missing or invalid.
    public func validateATProtocolCompliance() throws {
        guard atProtocolHandle != nil else {
            throw DIDDocumentValidatorError.missingOrInvalidHandle
        }
        guard atProtocolVerificationMethod != nil else {
            throw DIDDocumentValidatorError.missingOrInvalidSigningKey
        }
        guard let service = atProtocolPDSService else {
            throw DIDDocumentValidatorError.missingPDS
        }
        guard let url = service.serviceEndpoint.url,
              Self.isValidPDSURL(url, allowsInsecureLocalhost: true) else {
            throw DIDDocumentValidatorError.invalidPDSURL
        }
    }

    /// Returns a validated AT Protocol Personal Data Server (PDS) URL.
    ///
    /// - Parameter allowsInsecureLocalhost: Determines whether  `http://localhost` is accepted.
    /// Defaults to `false`.
    /// - Returns: The validated PDS URL.
    ///
    /// - Throws: `DIDDocumentValidatorError.missingPDS` or
    /// `DIDDocumentValidatorError.invalidPDSURL`.
    public func validatedATProtocolPDSURL(
        allowsInsecureLocalhost: Bool = false
    ) throws -> URL {
        guard let service = atProtocolPDSService else {
            throw DIDDocumentValidatorError.missingPDS
        }
        guard let url = service.serviceEndpoint.url,
              Self.isValidPDSURL(url, allowsInsecureLocalhost: allowsInsecureLocalhost) else {
            throw DIDDocumentValidatorError.invalidPDSURL
        }
        return url
    }

    /// Resolves a relative decentralized identifier (DID) against the document's identifier.
    ///
    /// - Parameters:
    ///   - documentID: The DID Document's DID.
    ///   - relativeURI: The absolute or relative DID to resolve against.
    /// - Returns: An absolute identifier string.
    private static func absoluteIdentifier(
        documentID: DID,
        relativeURI: DIDService.DIDRelativeURI
    ) -> String {
        switch relativeURI {
            case .fragment(let fragment):
                return "\(documentID)\(fragment)"
            case .absolute(let url):
                return url.absoluteString
        }
    }

    /// Determines whether an identifier names a fragment within a document.
    ///
    /// - Parameters:
    ///   - documentID: The document identifier.
    ///   - fragment: The expected fragment without `#`.
    ///   - candidate: The identifier to inspect.
    /// - Returns: `true` if the candidate is the relative or absolute form of the expected identifier,
    /// `false` if not.
    private static func matchesIdentifier(
        documentID: DID,
        fragment: String,
        candidate: DIDService.DIDRelativeURI
    ) -> Bool {
        return absoluteIdentifier(documentID: documentID, relativeURI: candidate) ==
            "\(documentID)#\(fragment)"
    }

    /// Determines whether a URL is a clean AT Protocol handle alias.
    ///
    /// - Parameter url: The URL to inspect.
    /// - Returns: `true` if the URL has the `at` scheme, a host, and no additional components,
    /// or `false` if not.
    private static func isValidATProtocolAlias(_ url: URL) -> Bool {
        return url.scheme == "at" &&
            url.host?.isEmpty == false &&
            (url.path.isEmpty || url.path == "/") &&
            url.user == nil &&
            url.password == nil &&
            url.query == nil &&
            url.fragment == nil
    }

    /// Determines whether a URL is a clean AT Protocol PDS endpoint.
    ///
    /// - Parameters:
    ///   - url: The URL to inspect.
    ///   - allowsInsecureLocalhost: Whether `http://localhost` is accepted.
    /// - Returns: `true` if the URL is a secure remote root URL or an allowed localhost root URL,
    /// or `false` if not.
    private static func isValidPDSURL(
        _ url: URL,
        allowsInsecureLocalhost: Bool
    ) -> Bool {
        let isSecureRemote = url.scheme?.lowercased() == "https" && url.host?.isEmpty == false
        let isAllowedLocalhost = allowsInsecureLocalhost &&
            url.scheme?.lowercased() == "http" &&
            url.host?.lowercased() == "localhost"
        return (isSecureRemote || isAllowedLocalhost) &&
            url.user == nil &&
            url.password == nil &&
            (url.path.isEmpty || url.path == "/") &&
            url.query == nil &&
            url.fragment == nil
    }
}

extension DIDDocument.DIDService.DIDServiceEndpoint {

    /// The URL when this endpoint is a single URI.
    public var url: URL? {
        guard case .uri(let url) = self else {
            return nil
        }
        return url
    }
}
