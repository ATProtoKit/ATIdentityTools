//
//  DIDDocument.swift
//  DIDCore
//
//  Created by Christopher Jr Riley on 2025-05-04.
//

import Foundation

/// Represents a DID document and its verification relationships and service endpoints.
public struct DIDDocument: Codable, Equatable, Sendable {

    /// The JSON-LD processing context. Optional.
    public let context: Context?

    /// The decentralized identifier (DID) described by the document.
    public let id: DID

    /// One or more controllers for the document. Optional.
    public let controller: DIDController?

    /// Alternative identifiers associated with the DID. Optional.
    public let alsoKnownAs: [URL]?

    /// Service entries exposed by the DID subject. Optional.
    public let service: [DIDService]?

    /// Authentication relationships in the document. Optional.
    public let authentication: [DIDAuthentication]?

    /// Verification methods or references in the document. Optional.
    public let verificationMethod: [DIDVerificationMethodOrReference]?

    /// Creates an instance of `DIDDocument`.
    ///
    /// - Parameters:
    ///   - context: The JSON-LD processing context. Optional. Defaults to `nil`.
    ///   - id: The decentralized identifier (DID) described by the document.
    ///   - controller: One or more controllers for the document. Optional. Defaults to `nil`.
    ///   - alsoKnownAs: Alternative identifiers associated with the DID. Optional. Defaults to `nil`.
    ///   - service: Service entries exposed by the DID subject. Optional. Defaults to `nil`.
    ///   - authentication: Authentication relationships in the document. Optional. Defaults to `nil`.
    ///   - verificationMethod: Verification methods or references. Optional. Defaults to `nil`.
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
