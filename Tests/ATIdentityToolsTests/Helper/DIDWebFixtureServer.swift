//
//  DIDWebFixtureServer.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-05.
//

import Foundation
import DIDCore

public struct DIDWebFixtureServer: Sendable {
    public let database: DIDWebFixtureStore
    public let port: Int

    public static func create(_ database: DIDWebFixtureStore, port: Int) -> DIDWebFixtureServer {
        return DIDWebFixtureServer(database: database, port: port)
    }

    public func getByPath(_ didPath: String?) async -> DIDDocument? {
        guard let didPath else { return nil }
        return await database.get(key: didPath)
    }

    public func getById(_ did: String?) async -> DIDDocument? {
        guard let did else { return nil }
        return await getByPath(Self.idToPath(did))
    }

    public func put(_ didDocument: DIDDocument) async {
        return await database.put(key: Self.idToPath(didDocument.id.description), value: didDocument)
    }

    public func delete(_ didOrDocument: String) async {
        await database.delete(key: Self.idToPath(didOrDocument))
    }

    public func delete(_ didDocument: DIDDocument) async {
        await delete(didDocument.id.description)
    }

    public static func idToPath(_ id: String) -> String {
        let parts = id.split(separator: ":").dropFirst(3).map(String.init)
        let decodedParts = parts.map { $0.removingPercentEncoding ?? $0 }
        let path = decodedParts.isEmpty ? "/.well-known/did.json" : "/" + decodedParts.joined(separator: "/") + "/did.json"
        return path
    }
}
