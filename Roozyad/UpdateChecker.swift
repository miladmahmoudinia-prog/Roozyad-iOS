import Foundation
import SwiftUI

enum StoreLinks {
    static let sibche = URL(string:"sibche://applications/350132")!
    static let fallback = URL(string:"https://sibche.com/")!
    static let manifest = URL(string:"https://raw.githubusercontent.com/miladmahmoudinia-prog/Roozyad-iOS/main/store/ios-version.json")!
    static var installedVersion: String {
        Bundle.main.object(forInfoDictionaryKey:"CFBundleShortVersionString") as? String ?? "1.0.0"
    }
}

@MainActor func openStorePage(_ openURL: OpenURLAction) {
    openURL(StoreLinks.sibche) { accepted in
        if !accepted { openURL(StoreLinks.fallback) }
    }
}

@MainActor final class UpdateChecker: ObservableObject {
    @Published var showUpdate = false
    @Published var showCheckResult = false
    @Published var checkResult = ""
    private var checking = false
    private var lastCheck: Date?
    private var promptedVersion: String?

    func check(manual: Bool = false) async {
        guard !ScreenshotMode.enabled, !checking else { return }
        if !manual, let lastCheck, Date().timeIntervalSince(lastCheck) < 60 { return }
        checking = true
        lastCheck = Date()
        defer { checking = false }
        do {
            var request = URLRequest(url:StoreLinks.manifest,cachePolicy:.reloadIgnoringLocalCacheData,timeoutInterval:8)
            request.setValue("application/json",forHTTPHeaderField:"Accept")
            let (data,response) = try await URLSession.shared.data(for:request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200, data.count < 8192 else { throw URLError(.badServerResponse) }
            let published = try JSONDecoder().decode(PublishedVersion.self,from:data)
            guard let newer = published.isNewer(than:StoreLinks.installedVersion) else { throw URLError(.cannotParseResponse) }
            if newer {
                if manual || promptedVersion != published.version {
                    promptedVersion = published.version
                    showUpdate = true
                }
            } else if manual {
                checkResult = "آخرین نسخه منتشرشده را دارید."
                showCheckResult = true
            }
        } catch {
            if manual {
                checkResult = "بررسی نسخه جدید انجام نشد. اینترنت را بررسی کنید یا مستقیماً به سیبچه بروید."
                showCheckResult = true
            }
        }
    }
}
