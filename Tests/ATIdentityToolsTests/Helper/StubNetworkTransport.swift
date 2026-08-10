//
//  StubNetworkTransport.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2026-07-27.
//

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import ATIdentityTools

public actor StubNetworkTransport: NetworkTransport {
    public struct Stub: Sendable {
        public let statusCode: Int
        public let body: Data

        public init(statusCode: Int = 200, body: Data) {
            self.statusCode = statusCode
            self.body = body
        }
    }

    private var stubs: [String: Stub] = [:]
    private var requestedURLs: [String] = []

    public init() {}

    public func register(url: String, statusCode: Int = 200, body: Data) {
        stubs[url] = Stub(statusCode: statusCode, body: body)
    }

    public func requests() -> [String] {
        return requestedURLs
    }

    public func response(
        for urlRequest: URLRequest
    ) async throws -> (httpURLResponse: HTTPURLResponse, responseBodyData: Data) {
        guard let url = urlRequest.url else {
            throw URLError(.badURL)
        }
        requestedURLs.append(url.absoluteString)

        guard let stub = stubs[url.absoluteString],
              let response = HTTPURLResponse(
                  url: url,
                  statusCode: stub.statusCode,
                  httpVersion: nil,
                  headerFields: nil
              ) else {
            throw URLError(.badServerResponse)
        }

        return (response, stub.body)
    }
}
