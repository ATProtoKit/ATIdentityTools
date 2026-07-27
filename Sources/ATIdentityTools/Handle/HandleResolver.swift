//
//  HandleResolver.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-22.
//

import Foundation
import DIDCore
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@preconcurrency import AsyncDNSResolver

/// An actor for resolving handles.
public actor HandleResolver: Sendable {

    /// The DNS subdomain used for handle-based discovery in the AT Protocol.
    public static let subdomain = "_atproto"

    /// The prefix indicating a DID record within a DNS TXT entry.
    public static let prefix: String = "did="

    /// The amount of time (in seconds) allowed for the request to run before it times out.
    public let timeout: Int

    /// An array of backup nameservers. Optional.
    public let backupNameservers: [String]?

    /// An array of IP addresses for the backup nameservers. Optional.
    public var backupNameserverIPs: [String]? = []

    /// A typealias function type that performs a DNS TXT lookup for the given name using a timeout and
    /// optional servers, returning the TXT record strings.
    ///
    /// - Parameters:
    ///   - name: The DNS name to query. (Example: "_atproto.example.com").
    ///   - timeout: The timeout, in seconds, to apply to the lookup.
    ///   - servers: An optional list of DNS server IP addresses to use for the query. Optional.
    /// - Returns: An array of TXT record strings returned by the DNS query.
    internal typealias DNSLookup = @Sendable (_ name: String, _ timeout: Int, _ servers: [String]?) async throws -> [String]

    /// A function used to perform DNS TXT lookups for handle resolution.
    private let dnsLookup: DNSLookup

    /// The URL session used to perform HTTP-based handle resolution requests.
    private let urlSession: URLSession

    /// The default, production DNS TXT lookup implementation for `HandleResolver`, which returns an array
    /// of TXT record settings returned by the DNS query..
    private static let liveDNSLookup: DNSLookup = { name, timeout, servers in
        try await Task.detached(priority: .utility) { () throws -> [String] in
            var options = CAresDNSResolver.Options.default
            options.timeoutMillis = Int32(timeout * 1_000)
            options.servers = servers
            let resolver = try AsyncDNSResolver(options: options)
            let txtResults = try await resolver.queryTXT(name: name)
            return txtResults.map(\.txt)
        }.value
    }

    /// Initializes an instance of `HandleResolver`.
    ///
    /// - Parameter options: A list of options for resolving handles. Optional. Defaults to `nil`.
    public init(options: HandleResolverOptions? = nil) {
        self.init(options: options, dnsLookup: Self.liveDNSLookup, urlSession: .shared)
    }

    /// Initializes a `HandleResolver` with custom DNS and HTTP clients.
    ///
    /// This initializer is useful for tests that need deterministic resolver behavior.
    ///
    /// - Parameters:
    ///   - options: A list of options for resolving handles. Optional. Defaults to `nil`.
    ///   - dnsLookup: A DNS TXT lookup implementation.
    ///   - urlSession: The URL session used for HTTP-based handle resolution.
    internal init(
        options: HandleResolverOptions? = nil,
        dnsLookup: @escaping DNSLookup,
        urlSession: URLSession
    ) {
        let timeout = options?.timeout ?? 3
        let backupNameservers = options?.backupNameservers

        self.timeout = timeout
        self.backupNameservers = backupNameservers
        self.dnsLookup = dnsLookup
        self.urlSession = urlSession
    }

    /// Resolves a handle to get a DID Document.
    ///
    /// - Parameter handle: The handle (domain) to resolve.
    /// - Returns: The resolved DID, or `nil` if not found.
    public func resolve(handle: String) async throws -> String? {
        try await withThrowingTaskGroup(of: String?.self) { group in
            // Launch DNS.
            group.addTask { @Sendable in
                try await self.resolveDNS(with: handle)
            }

            // Launch HTTP.
            group.addTask { @Sendable in
                try await self.resolveHTTP(with: handle)
            }

            // Return as soon as one task gives a non-nil result.
            for try await result in group {
                if let found = result {
                    group.cancelAll() // Cancels unfinished tasks.
                    return found
                }
            }
            // If we get here, both tasks failed.
            return try await resolveDNSBackup(with: handle)
        }
    }

    /// Resolves the DNS with a handle to get the DID Document.
    ///
    /// - Parameter handle: The handle to resolve.
    /// - Returns: The DID Document, or `nil` (if it can't find a valid one).
    func resolveDNS(with handle: String) async throws -> String? {
        do {
            let chunkedResults = try await self.dnsLookup("\(Self.subdomain).\(handle)", self.timeout, nil)

            return await self.parseDNSResult(chuckedResult: chunkedResults)
        } catch {
            return nil
        }
    }

    /// Fetches the DID document from the given handle using HTTP.
    ///
    /// - Parameter handle: The andle to resolve.
    /// - Returns: The DID Document, or `nil` (if the fetching fails).
    ///
    /// - Throws: An error if the URL is poorly constructed, or if the resolution fails.
    public func resolveHTTP(with handle: String) async throws -> String? {
        try await DIDUtilities.timed(milliseconds: UInt64(self.timeout)) {
            guard let host = URL(string: "https://\(handle)"),
        return try await DIDUtilities.timed(seconds: UInt64(self.timeout)) {
                  let wellKnownURL = URL(string: "/.well-known/atproto-did", relativeTo: host) else {
                throw URLError(.badURL)
            }

            do {
                let (data, _) = try await self.urlSession.data(from: wellKnownURL)

                // Convert data to text and get the first non-empty line.
                if let text = String(data: data, encoding: .utf8),
                   let firstLine = text.split(separator: "\n", omittingEmptySubsequences: true).first?.trimmingCharacters(in: .whitespacesAndNewlines),
                   firstLine.hasPrefix("did:") {

                    // Return the DID string if valid.
                    return String(firstLine)
                } else {
                    return nil
                }
            } catch {
                throw error
            }
        }
    }

    /// Resolves a handle using a backup DNS server.
    ///
    /// - Parameter handle: The handle to resolve.
    /// - Returns: A DID Document, or `nil` (if it can't find a valid one).
    public func resolveDNSBackup(with handle: String) async throws -> String? {
        try await DIDUtilities.timed(milliseconds: UInt64(self.timeout)) {
        return try await DIDUtilities.timed(seconds: UInt64(self.timeout)) {
            do {
                var chunkedResults: [String] = []

                let backupIPAddresses = await self.getBackupNameserverIPs()
                guard let backupIPAddresses = backupIPAddresses, backupIPAddresses.count > 0 else {
                    return nil
                }

                chunkedResults = try await self.dnsLookup(
                    "\(Self.subdomain).\(handle)",
                    self.timeout,
                    backupIPAddresses
                )

                return await self.parseDNSResult(chuckedResult: chunkedResults)
            } catch {
                return nil
            }
        }
    }

    /// Parses the results of a DNS TXT record lookup to extract a valid
    /// decentralized identifier (DID) value.
    ///
    /// - Parameter chuckedResult: An array of TXT records.
    /// - Returns: A valid TXT record, which contains a decentralized identifier (DID), or `nil`
    /// (if there is none).
    public func parseDNSResult(chuckedResult: [String]) async -> String? {
        let found = chuckedResult.filter { $0.hasPrefix(Self.prefix) }
        guard found.count == 1 else {
            return nil
        }

        return String(found[0].dropFirst(Self.prefix.count))
    }

    /// Gets or resolves the IP addresses for the backup nameservers.
    ///
    /// - Returns: An array of IP addresses for backup nameservers, or `nil` if no backup nameservers can
    /// be found.
    public func getBackupNameserverIPs() async -> [String]? {
        guard let backupNameservers = self.backupNameservers, !backupNameservers.isEmpty else {
            return backupNameservers
        }

        do {
            var options = CAresDNSResolver.Options.default
            options.timeoutMillis = Int32(self.timeout * 1_000)
            let resolver = try AsyncDNSResolver(options: options)
            var ipAddressResults: [String] = []

            for ipAddress in backupNameservers {
                let recordResult: String

                if ipAddress.contains(".") {
                    recordResult = try await resolver.queryA(name: ipAddress)[0].address.address
                } else if ipAddress.contains(":") {
                    recordResult = try await resolver.queryAAAA(name: ipAddress)[0].address.address
                } else {
                    continue
                }

                ipAddressResults.append(recordResult)
            }

            return ipAddressResults
        } catch {
            return nil
        }
    }
}
