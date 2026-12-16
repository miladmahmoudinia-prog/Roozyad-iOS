import Foundation

struct PublishedVersion: Codable {
    let version: String

    static func components(_ value: String) -> [Int]? {
        let parts = value.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...3).contains(parts.count),
              parts.allSatisfy({ !$0.isEmpty && $0.utf8.allSatisfy { (48...57).contains($0) } }) else { return nil }
        let numbers = parts.compactMap { Int($0) }
        guard numbers.count == parts.count else { return nil }
        return numbers + Array(repeating: 0, count: 3 - numbers.count)
    }

    func isNewer(than installed: String) -> Bool? {
        guard let latest = Self.components(version), let current = Self.components(installed) else { return nil }
        return current.lexicographicallyPrecedes(latest)
    }
}
