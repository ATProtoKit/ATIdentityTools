//
//  ResolverTestTransport.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-05.
//

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import DIDCore
@testable import ATIdentityTools

public actor ResolverTestTransport: NetworkTransport {
    private var plcDocuments: [String: DIDDocument] = [:]
    private var webServers: [Int: DIDWebFixtureServer] = [:]

    public func putPLCDocument(_ document: DIDDocument) {
        return plcDocuments[document.id.description] = document
    }

    public func putPLCDocument(_ document: DIDDocument, for did: String) {
        return plcDocuments[did] = document
    }

    internal func registerWebServer(_ server: DIDWebFixtureServer) {
        return webServers[server.port] = server
    }

    public func response(for request: URLRequest) async throws -> (httpURLResponse: HTTPURLResponse, responseBodyData: Data) {
        guard let url = request.url else {
            throw URLError(.badURL)
        }

        if url.host == "plc.test" {
            let didPath = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            let did = didPath.removingPercentEncoding ?? didPath

            if let document = plcDocuments[did] {
                return try didResponse(url: url, document: document)
            }
        }

        if let port = url.port, let server = webServers[port], let document = await server.getByPath(url.path) {
            return try didResponse(url: url, document: document)
        }

        guard let response = HTTPURLResponse(
            url: url,
            statusCode: 404,
            httpVersion: nil,
            headerFields: ["Content-Type": "text/plain"]
        ) else {
            throw URLError(.badServerResponse)
        }

        return (response, Data("Not found".utf8))
    }

    private func didResponse(url: URL, document: DIDDocument) throws -> (httpURLResponse: HTTPURLResponse, responseBodyData: Data) {
        let data = try JSONEncoder().encode(document)

        guard let response = HTTPURLResponse(
            url: url,
            statusCode: 200,
            httpVersion: nil,
            headerFields: ["Content-Type": "application/did+ld+json"]
        ) else {
            throw URLError(.badServerResponse)
        }

        return (response, data)
    }
}
