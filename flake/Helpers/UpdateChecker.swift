//
//  UpdateChecker.swift
//  SnowFlake
//
//  Created by Squair on 2026-11-25.
//

import Foundation
import Combine

struct GitHubRelease: Decodable {
    let tag_name: String
    let name: String?
    let html_url: String
    let prerelease: Bool
}

@MainActor
final class UpdateChecker: ObservableObject {
    static let shared = UpdateChecker()

    static let owner = "3devann-lab"
    static let repo = "SnowFlake"

    @Published var available = false
    @Published var latestTag = ""
    @Published var releaseURL = ""
    @Published var dismissed = false

    var currentVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0"
    }

    func check() async {
        let api = "https://api.github.com/repos/\(Self.owner)/\(Self.repo)/releases/latest"
        guard let url = URL(string: api) else { return }
        var req = URLRequest(url: url)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        req.setValue("SnowFlake-App", forHTTPHeaderField: "User-Agent")
        do {
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { return }
            let release = try JSONDecoder().decode(GitHubRelease.self, from: data)
            let tag = release.tag_name.trimmingCharacters(in: CharacterSet(charactersIn: "vV "))
            if Self.isNewer(tag, than: currentVersion) {
                latestTag = release.tag_name
                releaseURL = release.html_url
                available = true
            }
        } catch {
        }
    }

    static func isNewer(_ remote: String, than local: String) -> Bool {
        let r = parts(remote), l = parts(local)
        let n = max(r.count, l.count)
        for i in 0..<n {
            let a = i < r.count ? r[i] : 0
            let b = i < l.count ? l[i] : 0
            if a != b { return a > b }
        }
        return false
    }

    private static func parts(_ s: String) -> [Int] {
        s.split(whereSeparator: { $0 == "." || $0 == "-" })
            .compactMap { Int($0.prefix(while: { $0.isNumber })) }
    }
}
