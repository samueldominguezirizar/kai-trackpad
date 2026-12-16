import Foundation

// MARK: - Versiones

/// Compara versiones tipo `1.3.0`, `v1.3.1` o `2.0`. Los sufijos que no son
/// números (`1.3.1-beta`) cuentan como 0: la release «latest» de GitHub ya
/// excluye las preestrenos.
struct Version: Comparable {
    let parts: [Int]

    init(_ text: String) {
        var value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("v") || value.hasPrefix("V") { value.removeFirst() }
        parts = value.split(separator: ".").map { component in
            Int(component.prefix { $0.isNumber }) ?? 0
        }
    }

    static func == (lhs: Version, rhs: Version) -> Bool {
        compare(lhs, rhs) == 0
    }

    static func < (lhs: Version, rhs: Version) -> Bool {
        compare(lhs, rhs) < 0
    }

    private static func compare(_ lhs: Version, _ rhs: Version) -> Int {
        let count = max(lhs.parts.count, rhs.parts.count)
        for index in 0..<count {
            let left = index < lhs.parts.count ? lhs.parts[index] : 0
            let right = index < rhs.parts.count ? rhs.parts[index] : 0
            if left != right { return left < right ? -1 : 1 }
        }
        return 0
    }
}
