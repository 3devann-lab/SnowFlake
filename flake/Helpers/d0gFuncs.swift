//
//  wq_funcs.swift
//  flake
//	
//  Created by Squair on 2026-11-11.
//  Most funcs are from https://github.com/lostfnm/hotd0g/blob/main/poc/hotd0g/ContentView.swift
//

import SwiftUI
import UIKit
import Foundation
import UniformTypeIdentifiers
public class d0gFuncs{
    @StateObject private var mgr = Man.shared
    @State private var path = "/private/var/mobile/Containers/Data/Application"
    @State private var connected = false
    func connect() {
        let r = asDict(hd_connect())
        connected = r.bool("ok")
        print("connect: ok=\(connected) control=\(r["control"] ?? "?")")
    }
	
    // really the only func that changed,,
    func reachContainers(skipcheck: Bool = false) -> Bool{
        if !connected { connect() }

        let grant = asDict(hd_photos_grant(path))
        let res = grant.str("url")
        
        // can u read containers?
        guard grant.bool("ok"), !res.isEmpty else {
            print("[LP] can't read Application folder")
            return false
        }
        
        // gets list of containers
        let listing = asDict(hd_list(res))
        let conts = listing["entries"] as? [[AnyHashable: Any]] ?? []
        
        // only skip here incase u didnt have access before
        if !skipcheck{
            let e = UserDefaults.standard.value(forKey: "com.apple.PosterBoard") as? String ?? "err"
            if e != "err"{
                return true
            }
        }
        
        for dir in conts where dir.bool("isDir"){
            let name = dir.str("name")
            guard !name.isEmpty else {continue}
            // finds dir that has pb structure
            let wowie = "\(res)/\(name)/Library/Application Support/PRBPosterExtensionDataStore"
            guard FileManager.default.fileExists(atPath: wowie) else {continue}
            
            let full = "\(path)/\(name)"
            print("[LP] found PosterBoard: \(full)")
            save("com.apple.PosterBoard", full)
        }
        return true
    }

    func showIdentity() {
        let r = asDict(hd_identity())
        print("identity: bundle=\(r["bundleID"] ?? "?") os=\(r["os"] ?? "?") build=\(r["build"] ?? "?") uid=\(r["uid"] ?? "?")")
    }

    /// Prove the reach: resolve the path, then list it, read one file, and show the
    /// write capability via access(W_OK) / the issued token class — never a destructive write.
    private func report(route: String, grant: [AnyHashable: Any], resolvedKey: String) {
        let ok = grant.bool("ok")
        let resolved = grant.str(resolvedKey)
        let tokenClass = grant["tokenClass"] as? String ?? "none"
        print("[\(route)] ok=\(ok) resolved=\(resolved.isEmpty ? "?" : resolved) token=\(tokenClass)")
        guard ok, !resolved.isEmpty else {
            print("[\(route)] not reached: \(grant["error"] ?? grant["detail"] ?? "?")")
            return
        }

        // Write capability WITHOUT writing: access(W_OK) + the sandbox-extension token class.
        let writable = asDict(hd_status(resolved)).bool("writable")
        print("[\(route)] W_OK=\(writable) (token class '\(tokenClass)') — write capability proven, nothing written")

        // List the reached container and read the head of the first regular file.
        let entries = asDict(hd_list(resolved))["entries"] as? [[AnyHashable: Any]] ?? []
        print("[\(route)] listed \(entries.count) entries")
        for e in entries.prefix(8) {
            print("    \(e.bool("isDir") ? "d" : "-") \(e.str("name"))")
        }
        if let file = entries.first(where: { !$0.bool("isDir") }), !file.str("name").isEmpty {
            let name = file.str("name")
            let rd = asDict(hd_read(resolved + "/" + name, 0, 64))
            if rd.bool("ok"), let data = rd["data"] as? Data {
                print("[\(route)] read \(data.count) B from \(name): \(data.map { String(format: "%02x", $0) }.prefix(16).joined())")
            } else {
                print("[\(route)] read \(name) failed: errno=\(rd["errnoValue"] ?? "?")")
            }
        }
    }
    // not a w_q func but i DO NOT care dude
    func save(_ tostore: String, _ val: String){
        UserDefaults.standard.set(val, forKey: tostore)
        mgr.pbpath = val
        print("[SV] saved pb hash")
    }
    
}
private func asDict(_ v: Any?) -> [AnyHashable: Any] { v as? [AnyHashable: Any] ?? [:] }

private extension Dictionary where Key == AnyHashable {
    func str(_ k: String) -> String { self[k] as? String ?? "" }
    func bool(_ k: String) -> Bool { self[k] as? Bool ?? false }
}
#Preview {
    Text("SnowFlake").preferredColorScheme(.dark)
}
