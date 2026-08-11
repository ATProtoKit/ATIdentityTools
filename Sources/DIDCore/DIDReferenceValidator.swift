//
//  DIDReferenceValidator.swift
//  DIDCore
//
//  Created by Christopher Jr Riley on 2026-06-27.
//

import Foundation

/// Validates absolute and relative decentralized identifier (DID) references.
public enum DIDReferenceValidator {

    /// Determines whether a value is an absolute DID reference.
    ///
    /// - Parameter value: The value to inspect.
    /// - Returns: `true` if the value contains a valid DID followed by one valid, nonempty fragment,
    /// or `false` if it doesn't.
    public static func isValidAbsolute(_ value: String) -> Bool {
        guard let components = Self.components(of: value),
              (try? DID(components.did)) != nil else {
            return false
        }
        return URIFragmentValidator.isValidFragment(components.fragment)
    }

    /// Determines whether a value is an AT Protocol-compatible absolute DID reference.
    ///
    /// - Parameter value: The value to inspect.
    /// - Returns: `true` if the value contains an AT Protocol-compatible DID followed by one valid,
    /// nonempty fragment, or `false` if it doesn't.
    public static func isValidATProtocolAbsolute(_ value: String) -> Bool {
        guard let components = Self.components(of: value),
              DID.isValidForATProtocol(components.did) else {
            return false
        }
        return URIFragmentValidator.isValidFragment(components.fragment)
    }

    /// Determines whether a value is a relative DID fragment reference.
    ///
    /// - Parameters:
    ///   - value: The value to inspect.
    ///   - fragment: Optional. A specific fragment value to require. Defaults to `nil`.
    /// - Returns: `true` if the value begins with one `#` and contains a valid, nonempty fragment, or
    /// `false` if it doesn't.
    public static func isValidRelative(_ value: String, fragment: String? = nil) -> Bool {
        guard value.hasPrefix("#"),
              value.count > 1,
              !value.dropFirst().contains("#") else {
            return false
        }

        let candidate = String(value.dropFirst())
        guard fragment == nil || candidate == fragment else {
            return false
        }
        return URIFragmentValidator.isValidFragment(candidate)
    }

    /// Separates an absolute reference into its DID and fragment components.
    ///
    /// - Parameter value: The absolute reference to separate.
    /// - Returns: A tuple, containing a decentralized identifier (DID) and fragment component, or `nil` if
    /// the shape is invalid.
    private static func components(of value: String) -> (did: String, fragment: String)? {
        let parts = value.split(separator: "#", omittingEmptySubsequences: false)
        guard parts.count == 2,
              !parts[0].isEmpty,
              !parts[1].isEmpty else {
            return nil
        }
        return (String(parts[0]), String(parts[1]))
    }
}
