//
//  DIDDocumentTests.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2025-05-21.
//

import Testing
@testable import ATIdentityTools

@Suite
public struct `DID Parsing` {

    @Test
    public func `Throws on bad DID document`() async throws {
        let did = "did:plc:yk4dd2qkboz2yv6tpubpc6co"
        let docJSON = """
        {
          "ideep": "did:plc:yk4dd2qkboz2yv6tpubpc6co",
          "blah": [
            "https://dholms.xyz"
          ],
          "zoot": [
            {
              "id": "#elsewhere",
              "type": "EcdsaSecp256k1VerificationKey2019",
              "controller": "did:plc:yk4dd2qkboz2yv6tpubpc6co",
              "publicKeyMultibase": "zQYEBzXeuTM9UR3rfvNag6L3RNAs5pQZyYPsomTsgQhsxLdEgCrPTLgFna8yqCnxPpNT7DBk6Ym3dgPKNu86vt9GR"
            }
          ],
          "yarg": []
        }
        """

        let resolver = DIDResolver()

        await #expect(throws: Error.self) {
            _ = try await resolver.validateDIDDocument(docJSON, did: did)
        }
    }

    @Test
    public func `Parses legacy DID format`() async throws {
        let did = "did:plc:yk4dd2qkboz2yv6tpubpc6co"
        let docJSON = """
        {
          "@context": [
            "https://www.w3.org/ns/did/v1",
            "https://w3id.org/security/suites/secp256k1-2019/v1"
          ],
          "id": "did:plc:yk4dd2qkboz2yv6tpubpc6co",
          "alsoKnownAs": [
            "at://dholms.xyz"
          ],
          "verificationMethod": [
            {
              "id": "#atproto",
              "type": "EcdsaSecp256k1VerificationKey2019",
              "controller": "did:plc:yk4dd2qkboz2yv6tpubpc6co",
              "publicKeyMultibase": "zQYEBzXeuTM9UR3rfvNag6L3RNAs5pQZyYPsomTsgQhsxLdEgCrPTLgFna8yqCnxPpNT7DBk6Ym3dgPKNu86vt9GR"
            }
          ],
          "service": [
            {
              "id": "#atproto_pds",
              "type": "AtprotoPersonalDataServer",
              "serviceEndpoint": "https://bsky.social"
            }
          ]
        }
        """

        let resolver = DIDResolver()
        let document = try await resolver.validateDIDDocument(docJSON, did: did)
        let atpData = try #require(ATProtocolDataUtilities.parseToATProtoDocument(didDocument: document))

        #expect(atpData.did == did)
        #expect(atpData.handle == "dholms.xyz")
        #expect(atpData.pds == "https://bsky.social")
        #expect(atpData.signingKey == "did:key:zQ3shXjHeiBuRCKmM36cuYnm7YEMzhGnCmCyW92sRJ9pribSF")
    }

    @Test
    public func `Parses newer Multikey DID format`() async throws {
        let did = "did:plc:yk4dd2qkboz2yv6tpubpc6co"
        let docJSON = """
        {
          "@context": [
            "https://www.w3.org/ns/did/v1",
            "https://w3id.org/security/multikey/v1",
            "https://w3id.org/security/suites/secp256k1-2019/v1"
          ],
          "id": "did:plc:yk4dd2qkboz2yv6tpubpc6co",
          "alsoKnownAs": [
            "at://dholms.xyz"
          ],
          "verificationMethod": [
            {
              "id": "did:plc:yk4dd2qkboz2yv6tpubpc6co#atproto",
              "type": "Multikey",
              "controller": "did:plc:yk4dd2qkboz2yv6tpubpc6co",
              "publicKeyMultibase": "zQ3shXjHeiBuRCKmM36cuYnm7YEMzhGnCmCyW92sRJ9pribSF"
            }
          ],
          "service": [
            {
              "id": "#atproto_pds",
              "type": "AtprotoPersonalDataServer",
              "serviceEndpoint": "https://bsky.social"
            }
          ]
        }
        """

        let resolver = DIDResolver()
        let document = try await resolver.validateDIDDocument(docJSON, did: did)
        let atpData = try #require(ATProtocolDataUtilities.parseToATProtoDocument(didDocument: document))

        #expect(atpData.did == did)
        #expect(atpData.handle == "dholms.xyz")
        #expect(atpData.pds == "https://bsky.social")
        #expect(atpData.signingKey == "did:key:zQ3shXjHeiBuRCKmM36cuYnm7YEMzhGnCmCyW92sRJ9pribSF")
    }
}
