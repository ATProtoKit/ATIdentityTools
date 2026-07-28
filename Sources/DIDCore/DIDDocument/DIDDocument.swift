//
//  DIDDocument.swift
//  DIDCore
//
//  Created by Christopher Jr Riley on 2025-05-04.
//

import Foundation

/// Represents a DID document and its verification relationships and service endpoints.
///
/// Related types remain nested under `DIDDocument` even though their implementations are split across
/// focused source files. This keeps call sites such as `DIDDocument.DIDService` self-describing while
/// making the implementation easier to navigate.
public struct DIDDocument: Codable, Equatable, Sendable {

    /// Optional. The JSON-LD processing context.
    public let context: Context?

    /// The decentralized identifier (DID) described by the document.
    public let id: DID

    /// Optional. One or more controllers for the document.
    public let controller: DIDController?

    /// Optional. Alternative identifiers associated with the DID.
    public let alsoKnownAs: [URL]?

    /// Optional. Service entries exposed by the DID subject.
    public let service: [DIDService]?

    /// Optional. Authentication relationships in the document.
    public let authentication: [DIDAuthentication]?

    /// Optional. Verification methods or references in the document.
    public let verificationMethod: [DIDVerificationMethodOrReference]?

    /// Creates a DID document.
    ///
    /// - Parameters:
    ///   - context: Optional. The JSON-LD processing context. Defaults to `nil`.
    ///   - id: The decentralized identifier (DID) described by the document.
    ///   - controller: Optional. One or more controllers for the document. Defaults to `nil`.
    ///   - alsoKnownAs: Optional. Alternative identifiers associated with the DID. Defaults to `nil`.
    ///   - service: Optional. Service entries exposed by the DID subject. Defaults to `nil`.
    ///   - authentication: Optional. Authentication relationships in the document. Defaults to `nil`.
    ///   - verificationMethod: Optional. Verification methods or references. Defaults to `nil`.
    public init(
        context: Context? = nil,
        id: DID,
        controller: DIDController? = nil,
        alsoKnownAs: [URL]? = nil,
        service: [DIDService]? = nil,
        authentication: [DIDAuthentication]? = nil,
        verificationMethod: [DIDVerificationMethodOrReference]? = nil
    ) {
        self.context = context
        self.id = id
        self.controller = controller
        self.alsoKnownAs = alsoKnownAs
        self.service = service
        self.authentication = authentication
        self.verificationMethod = verificationMethod
    }

    /// Maps Swift property names to DID document JSON keys.
    private enum CodingKeys: String, CodingKey {
        case context = "@context"
        case id
        case controller
        case alsoKnownAs
        case service
        case authentication
        case verificationMethod
    }
}
