//
//  DIDWebFixtureStore.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-05.
//

import Foundation
import ATCommonWeb

public actor DIDWebFixtureStore {
    private var store: [String: DIDDocument] = [:]

    public static func memory() -> DIDWebFixtureStore {
        return DIDWebFixtureStore()
    }

    public func put(key: String, value: DIDDocument) {
        return store[key] = value
    }

    public func get(key: String) -> DIDDocument? {
        return store[key]
    }

    public func has(key: String) -> Bool {
        return store[key] != nil
    }

    public func delete(key: String) {
        store.removeValue(forKey: key)
    }
}
