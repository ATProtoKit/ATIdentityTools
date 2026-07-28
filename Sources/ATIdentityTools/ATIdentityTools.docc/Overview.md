# ``ATIdentityTools``

@Metadata {
    @PageImage(
        purpose: icon, 
        source: "atidentitytools_icon", 
        alt: "A technology icon representing the ATIdentityTools framework.")
    @PageColor(blue)
}

Identify and validate identities in the AT Protocol.

## Overview

ATIdentityTools is a Swift library that manages identities within the AT Protocol. It’s an essential package for handling identities effectively. It provides functionalities for finding, resolving, and validating identities, all while being lightweight and small in your project.

You can use it in ATProtoKit packages or alongside AT Protocol packages unrelated to ATProtoKit.

A child package, DIDCore, is also available, which specifically lets you identify and validate decentralized identifiers (DIDs).

## Quick Example

```swift
import ATIdentityTools

do {
    var resolver = IdentityResolver(
        handleOptions: HandleResolverOptions(timeout: 3),
        didOptions: DIDResolverOptions(
            timeout: 3,
            didCache: MemoryCache()
        )
    )

    let identity = try await resolver.resolveVerifiedIdentity(
        handle: "atproto.com"
    )

    print("Handle: \(identity.handle)")
    print("DID: \(identity.did)")
    print("PDS: \(identity.pds.absoluteString)")
} catch {
    print(error)
}
```

ATIdentityTools is fully open source under the [Apache 2.0 license](https://github.com/ATProtoKit/ATIdentityTools/blob/main/LICENSE.md). You can take a look at it and make contributions to it [on GitHub](https://github.com/ATProtoKit/ATIdentityTools).

## Topics

### Resolvers

- ``HandleResolver``
- ``HandleResolverOptions``
- ``DIDResolver``
- ``DIDResolverOptions``
- ``DIDPLCResolver``
- ``DIDWebResolver``
- ``DIDDocumentResolverProtocol``
- ``IdentityResolver``

### Networking

- ``NetworkTransport``
- ``URLSessionNetworkTransport``

### Identity Container

- ``VerifiedIdentity``
- ``ATProtoData``
- ``HandleResolutionMethod``
- ``HandleResolutionFailure``

### Caching

- ``DIDCache``
- ``CacheFreshness``
- ``CacheResult``
- ``MemoryCache``
- ``MemoryCache/CacheValue``

### Utilities

- ``ATProtocolDataUtilities``
- ``DIDUtilities``

### Error Handling

- ``ATIdentityToolsError``
- ``ATProtoDocumentError``
- ``DIDResolverError``
- ``HandleResolverError``
- ``VerifiedIdentityError``
- ``TimeoutError``
