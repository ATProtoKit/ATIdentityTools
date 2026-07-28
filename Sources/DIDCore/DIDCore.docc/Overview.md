# ``DIDCore``

Identify and validate Decentralized Identifiers in the AT Protocol.

## Overview

``DIDCore`` is a foundational Swift package for working with Decentralized Identifiers (DIDs) as specified by the [W3C DID Specifications](https://www.w3.org/TR/did-core/) and used in the AT Protocol ecosystem. This library enables developers to construct, validate, parse, and work with DIDs and DID Documents—ensuring strict compliance with both the W3C standards and AT Protocol-specific requirements.

A Decentralized Identifier (DID) is a unique string, such as `did:example:123456`, that identifies an entity in a decentralized system. DIDs are used for identity, authentication, and data integrity across decentralized networks.

DIDCore accepts any DID whose method name and method-specific identifier conform to DID Core syntax. It also provides specialized representations for `did:plc` and `did:web`, the two DID methods supported by AT Protocol identity resolution.

Further reading: [The DID section](https://atproto.com/specs/did) of the AT Protocol documentation.

### What DIDCore provides

- Parses and validates general DID syntax without restricting callers to a closed list of DID methods.
- Enforces method-specific rules for `did:plc` and `did:web` identifiers.
- Provides separate helpers for determining whether a DID is supported by AT Protocol identity resolution.
- Includes robust, type-safe representations of DIDs and DID Documents.
- Ensures DID Documents are compliant with both the W3C and AT Protocol.

## Quick Example

```swift
import DIDCore

do {
    let did = try DID("did:example:123456")
    let document = DIDDocument(id: did)

    try document.validateW3CCompliance()

    print("DID: \(document.id)")
    print("Supported by AT Protocol: \(DID.isValidForATProtocol(document.id.description))")
} catch {
    print(error)
}
```

ATIdentityTools is fully open source under the [Apache 2.0 license](https://github.com/ATProtoKit/ATIdentityTools/blob/main/LICENSE.md). You can take a look at it and make contributions to it [on GitHub](https://github.com/ATProtoKit/ATIdentityTools).

## Topics

### DIDs

- ``DID``
- ``DIDProtocol``

### DID Methods

- ``DIDPLCIdentifier``
- ``DIDWebIdentifier``
- ``DIDMethod``

### DID Documents

- ``DIDDocument``
- ``DIDDocument/Context``
- ``DIDDocument/DIDController``
- ``DIDDocument/DIDService``
- ``DIDDocument/DIDService/DIDRelativeURI``
- ``DIDDocument/DIDService/DIDServiceType``
- ``DIDDocument/DIDService/DIDServiceEndpoint``
- ``DIDDocument/DIDAuthentication``
- ``DIDDocument/DIDVerificationMethod``
- ``DIDDocument/DIDVerificationMethodOrReference``

### Utilities

- ``DIDReferenceValidator``
- ``URIFragmentValidator``

### Error Handling

- ``DIDError``
- ``DIDValidatorError``
- ``DIDDocumentValidatorError``
