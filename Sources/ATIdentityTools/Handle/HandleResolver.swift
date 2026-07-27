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

    /// A function type that performs a DNS TXT lookup for the given name using a timeout and
    /// optional servers, returning the TXT record strings.
    ///
    /// - Parameters:
    ///   - name: The DNS name to query. (Example: "_atproto.example.com").
    ///   - timeout: The timeout, in seconds, to apply to the lookup.
    ///   - servers: An optional list of DNS server IP addresses to use for the query. Optional.
    /// - Returns: An array of TXT record strings returned by the DNS query.
    internal typealias DNSLookup = @Sendable (_ name: String, _ timeout: Int, _ servers: [String]?) async throws -> [String]

    /// A function type that resolves a nameserver host name to IP addresses.
    ///
    /// - Parameters:
    ///   - name: The nameserver host name or IP address.
    ///   - timeout: The timeout in seconds.
    /// - Returns: The resolved IP addresses.
    internal typealias DNSAddressLookup = @Sendable (_ name: String, _ timeout: Int) async throws -> [String]

    /// A function used to perform DNS TXT lookups for handle resolution.
    private let dnsLookup: DNSLookup

    /// The function used to resolve backup nameserver addresses.
    private let dnsAddressLookup: DNSAddressLookup

    /// The transport used for HTTP-based handle resolution.
    private let networkTransport: NetworkTransport

    /// The default, production DNS TXT lookup implementation for `HandleResolver`, which returns an array
    /// of TXT record settings returned by the DNS query..
    private static let liveDNSLookup: DNSLookup = { name, timeout, servers in
        var options = CAresDNSResolver.Options.default
        options.timeoutMillis = Int32(timeout * 1_000)
        options.servers = servers
        let resolver = try AsyncDNSResolver(options: options)
        let txtResults = try await resolver.queryTXT(name: name)
        return txtResults.map(\.txt)
    }

    /// The production nameserver address lookup.
    internal static let liveDNSAddressLookup: DNSAddressLookup = { name, timeout in
        if HandleResolver.isIPAddress(name) {
            return [name]
        }

        var options = CAresDNSResolver.Options.default
        options.timeoutMillis = Int32(timeout * 1_000)
        let resolver = try AsyncDNSResolver(options: options)
        let ipv4Addresses = try await resolver.queryA(name: name).map(\.address.address)
        let ipv6Addresses = (try? await resolver.queryAAAA(name: name).map(\.address.address)) ?? []
        return ipv4Addresses + ipv6Addresses
    }

    /// Initializes an instance of `HandleResolver`.
    ///
    /// - Parameter options: A list of options for resolving handles. Optional. Defaults to `nil`.
    public init(options: HandleResolverOptions? = nil) {
        self.init(
            options: options,
            dnsLookup: Self.liveDNSLookup,
            dnsAddressLookup: Self.liveDNSAddressLookup,
            networkTransport: URLSessionNetworkTransport()
        )
    }

    /// Initializes a `HandleResolver` with custom DNS and HTTP clients.
    ///
    /// This initializer is useful for tests that need deterministic resolver behavior.
    ///
    /// - Parameters:
    ///   - options: A list of options for resolving handles. Optional. Defaults to `nil`.
    ///   - dnsLookup: A DNS TXT lookup implementation.
    ///   - dnsAddressLookup: A nameserver address lookup implementation.
    ///   - networkTransport: The transport used for HTTP-based handle resolution.
    internal init(
        options: HandleResolverOptions? = nil,
        dnsLookup: @escaping DNSLookup,
        dnsAddressLookup: @escaping DNSAddressLookup,
        networkTransport: NetworkTransport = URLSessionNetworkTransport()
    ) {
        let timeout = options?.timeout ?? 3
        let backupNameservers = options?.backupNameservers

        self.timeout = timeout
        self.backupNameservers = backupNameservers
        self.dnsLookup = dnsLookup
        self.dnsAddressLookup = dnsAddressLookup
        self.networkTransport = networkTransport
    }

    /// Initializes a handle resolver with custom DNS and URL session implementations.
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
        self.init(
            options: options,
            dnsLookup: dnsLookup,
            dnsAddressLookup: HandleResolver.liveDNSAddressLookup,
            networkTransport: URLSessionNetworkTransport(urlSession: urlSession)
        )
    }

    /// Normalizes and validates a user-entered AT Protocol handle.
    ///
    /// - Parameter handle: The user-entered handle.
    /// - Returns: The lowercase normalized handle.
    ///
    /// - Throws: `HandleResolverError.invalidHandle` when the value is not a valid domain handle.
    public nonisolated static func normalize(handle: String) throws -> String {
        let normalized = handle
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        guard normalized.count <= 253,
              !normalized.hasPrefix("."),
              !normalized.hasSuffix(".") else {
            throw HandleResolverError.invalidHandle(handle: handle)
        }

        let labels = normalized.split(separator: ".", omittingEmptySubsequences: false)
        guard labels.count >= 2,
              labels.allSatisfy({ label in
                  guard !label.isEmpty,
                        label.count <= 63,
                        label.first != "-",
                        label.last != "-" else {
                      return false
                  }
                  return label.unicodeScalars.allSatisfy {
                      let value = $0.value
                      let isDigit = (48...57).contains(value)
                      let isLowercaseLetter = (97...122).contains(value)
                      return isDigit || isLowercaseLetter || value == 45
                  }
              }),
              let topLevelLabel = labels.last,
              topLevelLabel.contains(where: { $0.isLetter }) else {
            throw HandleResolverError.invalidHandle(handle: handle)
        }

        return normalized
    }

    /// Resolves a handle to get a DID Document.
    ///
    /// - Parameter handle: The handle (domain) to resolve.
    /// - Returns: The resolved Decentralized Identifier (DID), or `nil` if not found.
    public func resolve(handle: String) async throws -> String? {
        let normalizedHandle = try Self.normalize(handle: handle)
        let dnsResult: String?

        do {
            dnsResult = try await resolveDNS(with: normalizedHandle)
        } catch let error as HandleResolverError {
            if case .conflictingDNSRecords = error {
                throw error
            }
            dnsResult = nil
        } catch {
            dnsResult = nil
        }

        let httpResult = try? await resolveHTTP(with: normalizedHandle)

        if let dnsResult {
            return dnsResult
        }
        if let httpResult {
            return httpResult
        }
        return try await resolveDNSBackup(with: normalizedHandle)
    }

    /// Resolves the DNS with a handle to get the DID Document.
    ///
    /// - Parameter handle: The handle to resolve.
    /// - Returns: The DID Document, or `nil` (if it can't find a valid one).
    public func resolveDNS(with handle: String) async throws -> String? {
        let normalizedHandle = try Self.normalize(handle: handle)
        let chunkedResults = try await self.dnsLookup("\(Self.subdomain).\(normalizedHandle)", self.timeout, nil)
        return try await self.parseDNSResult(chuckedResult: chunkedResults, handle: normalizedHandle)
    }

    /// Fetches the DID document from the given handle using HTTP.
    ///
    /// - Parameter handle: The andle to resolve.
    /// - Returns: The DID Document, or `nil` (if the fetching fails).
    ///
    /// - Throws: An error if the URL is poorly constructed, or if the resolution fails.
    public func resolveHTTP(with handle: String) async throws -> String? {
        let normalizedHandle = try Self.normalize(handle: handle)
        guard timeout > 0 else {
            throw TimeoutError.timeout
        }

        return try await DIDUtilities.timed(seconds: UInt64(self.timeout)) {
            guard let host = URL(string: "https://\(normalizedHandle)"),
                  let wellKnownURL = URL(string: "/.well-known/atproto-did", relativeTo: host) else {
                throw URLError(.badURL)
            }

            var request = URLRequest(url: wellKnownURL)
            request.httpMethod = "GET"
            request.setValue("text/plain", forHTTPHeaderField: "Accept")
            let (response, data) = try await self.networkTransport.response(for: request)

            guard (200..<300).contains(response.statusCode) else {
                throw DIDResolverError.requestFailed(
                    resolver: "HandleResolver",
                    code: response.statusCode,
                    message: HTTPURLResponse.localizedString(forStatusCode: response.statusCode)
                )
            }

            guard let text = String(data: data, encoding: .utf8) else {
                return nil
            }

            let candidate = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return Self.isValidATProtocolDID(candidate) ? candidate : nil
        }
    }

    /// Resolves a handle using a backup DNS server.
    ///
    /// - Parameter handle: The handle to resolve.
    /// - Returns: A DID Document, or `nil` (if it can't find a valid one).
    public func resolveDNSBackup(with handle: String) async throws -> String? {
        let normalizedHandle = try Self.normalize(handle: handle)
        guard timeout > 0 else {
            throw TimeoutError.timeout
        }

        return try await DIDUtilities.timed(seconds: UInt64(self.timeout)) {
            do {
                let backupIPAddresses = await self.getBackupNameserverIPs()
                guard let backupIPAddresses = backupIPAddresses, backupIPAddresses.count > 0 else {
                    return nil
                }

                let chunkedResults = try await self.dnsLookup(
                    "\(Self.subdomain).\(normalizedHandle)",
                    self.timeout,
                    backupIPAddresses
                )

                return try await self.parseDNSResult(chuckedResult: chunkedResults, handle: normalizedHandle)
            } catch {
                return nil
            }
        }
    }

    /// Parses the results of a DNS TXT record lookup to extract a valid
    /// decentralized identifier (DID) value.
    ///
    /// - Parameters:
    ///   - chuckedResult: An array of TXT records.
    ///   - handle: The handle whose records were queried. Defaults to `"unknown"`.
    /// - Returns: A valid TXT record, which contains a decentralized identifier (DID), or `nil`
    /// (if there is none).
    public func parseDNSResult(chuckedResult: [String], handle: String = "unknown") async throws -> String? {
        let candidates = chuckedResult.compactMap { record -> String? in
            let trimmedRecord = record.trimmingCharacters(in: .whitespacesAndNewlines)
            guard trimmedRecord.hasPrefix(Self.prefix) else {
                return nil
            }
            let candidate = String(trimmedRecord.dropFirst(Self.prefix.count))
            return Self.isValidATProtocolDID(candidate) ? candidate : nil
        }
        let distinctCandidates = Set(candidates)

        guard distinctCandidates.count <= 1 else {
            throw HandleResolverError.conflictingDNSRecords(handle: handle)
        }
        guard let result = distinctCandidates.first else {
            return nil
        }

        return result
    }

    /// Gets or resolves the IP addresses for the backup nameservers.
    ///
    /// - Returns: An array of IP addresses for backup nameservers, or `nil` if no backup nameservers can
    /// be found.
    public func getBackupNameserverIPs() async -> [String]? {
        if let backupNameserverIPs, !backupNameserverIPs.isEmpty {
            return backupNameserverIPs
        }

        guard let backupNameservers = self.backupNameservers, !backupNameservers.isEmpty else {
            return backupNameservers
        }

        do {
            var ipAddressResults: [String] = []

            for nameserver in backupNameservers {
                let resolvedAddresses = try await dnsAddressLookup(nameserver, timeout)
                ipAddressResults.append(contentsOf: resolvedAddresses)
            }

            let uniqueResults = Array(Set(ipAddressResults)).sorted()
            backupNameserverIPs = uniqueResults
            return uniqueResults
        } catch {
            return nil
        }
    }

    /// Determines whether a string is an IPv4 or IPv6 address.
    ///
    /// - Parameter value: The value to inspect.
    /// - Returns: `true` when the value resembles an IP address.
    private nonisolated static func isIPAddress(_ value: String) -> Bool {
        if value.contains(":") {
            return value.unicodeScalars.allSatisfy {
                CharacterSet(charactersIn: "0123456789abcdefABCDEF:").contains($0)
            }
        }

        let parts = value.split(separator: ".", omittingEmptySubsequences: false)
        return parts.count == 4 && parts.allSatisfy { part in
            guard let number = Int(part) else {
                return false
            }
            return (0...255).contains(number)
        }
    }

    /// Determines whether a string is a valid AT Protocol Decentralized Identifier (DID).
    ///
    /// - Parameter did: The Decentralized Identifier (DID) to validate.
    /// - Returns: `true` when the Decentralized Identifier (DID) is a valid `did:plc` or supported `did:web` value.
    private nonisolated static func isValidATProtocolDID(_ did: String) -> Bool {
        if did.hasPrefix("did:plc:") {
            return (try? DIDPLCIdentifier.validate(did: did)) != nil
        }
        if did.hasPrefix("did:web:") {
            return (try? DIDWebIdentifier.validate(did: did)) != nil
        }
        return false
    }
}
