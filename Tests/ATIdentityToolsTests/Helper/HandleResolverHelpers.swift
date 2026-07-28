//
//  HandleResolverHelpers.swift
//  ATIdentityTools
//
//  Created by Christopher Jr Riley on 2026-07-03.
//

@testable import ATIdentityTools

public enum HandleResolverHelpers {
    public static let dnsLookup: HandleResolver.DNSLookup = { name, _, _ in
        switch name {
            case "_atproto.simple.test":
                return ["did=did:plc:abcdefghijklmnopqrstuvwx"]
            case "_atproto.noisy.test":
                return [
                    "blah blah blah",
                    "did:example:fakeDid",
                    "atproto=did:example:fakeDid",
                    "did=did:plc:bcdefghijklmnopqrstuvwxy",
                    "chunk long domain aspdfoiuwerpoaisdfupasodfiuaspdfoiuasdpfoiausdfpaosidfuaspodifuaspdfoiuasdpfoiasudfpasodifuaspdofiuaspdfoiuasdapsodfiuweproiasudfpoasidfu"
                ]
            case "_atproto.bad.test":
                return [
                    "blah blah blah",
                    "did:example:fakeDid",
                    "atproto=did:example:fakeDid",
                    "chunk long domain aspdfoiuwerpoaisdfupasodfiuaspdfoiuasdpfoiausdfpaosidfuaspodifuaspdfoiuasdpfoiasudfpasodifuaspdofiuaspdfoiuasdapsodfiuweproiasudfpoasidfu"
                ]
            case "_atproto.multi.test":
                return [
                    "did=did:plc:abcdefghijklmnopqrstuvwx",
                    "did=did:plc:bcdefghijklmnopqrstuvwxy"
                ]
            default:
                return []
        }
    }
}
