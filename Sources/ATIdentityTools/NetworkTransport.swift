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
public protocol NetworkTransport: Sendable {

    /// Executes a URL request and returns an HTTP response with its raw body data.
    ///
    /// - Parameter urlRequest: The URL request to execute.
    /// - Returns: A tuple containing the received `HTTPURLResponse` (`httpURLResponse`) and the raw
    /// response body `Data` (`responseBodyData`).
    func response(for urlRequest: URLRequest) async throws -> (httpURLResponse: HTTPURLResponse, responseBodyData: Data)
}

/// Uses a `URLSession` to fulfill `NetworkTransport` requests.
public struct URLSessionNetworkTransport: NetworkTransport {

    /// The underlying `URLSession` used to perform network requests.
    private let urlSession: URLSession

    /// Creates a session-backed network transport.
    ///
    /// - Parameter urlSession: The session used to perform requests.
    public init(urlSession: URLSession = .shared) {
        self.urlSession = urlSession
    }

    /// Executes a URL request and validates that the response is an HTTP response.
    ///
    /// - Parameter urlRequest: The URL request to execute.
    /// - Returns: A tuple containing the received `HTTPURLResponse` (`httpURLResponse`) and the raw
    /// response body `Data` (`responseBodyData`).
    ///
    /// - Throws: A URL loading error or `URLError.badServerResponse` for a non-HTTP response.
    public func response(for urlRequest: URLRequest) async throws -> (httpURLResponse: HTTPURLResponse, responseBodyData: Data) {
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
