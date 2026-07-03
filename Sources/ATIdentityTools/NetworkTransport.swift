//
//  DIDResolver.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-21.
//

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Performs HTTP requests for resolver implementations.
protocol NetworkTransport: Sendable {

    /// Executes a URL request and returns an HTTP response with its raw body data.
    func response(for urlRequest: URLRequest) async throws -> (httpURLResponse: HTTPURLResponse, responseBodyData: Data)
}

/// Uses a `URLSession` to fulfill `NetworkTransport` requests.
struct URLSessionNetworkTransport: NetworkTransport {
    private let urlSession: URLSession

    /// Creates a session-backed network transport.
    ///
    /// - Parameter urlSession: The session used to perform requests.
    init(urlSession: URLSession = .shared) {
        self.urlSession = urlSession
    }

    func response(for urlRequest: URLRequest) async throws -> (httpURLResponse: HTTPURLResponse, responseBodyData: Data) {
        let (responseBodyData, urlResponse) = try await urlSession.data(for: urlRequest)

        guard let httpURLResponse = urlResponse as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        return (
            httpURLResponse: httpURLResponse,
            responseBodyData: responseBodyData
        )
    }
}
