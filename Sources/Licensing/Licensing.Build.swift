public import ISO_8601_1
public import Time

extension Licensing {
    public struct Build: Hashable, Sendable {
        public var features: ISO.`8601`.`1`.CalendarDate
        public var release: ISO.`8601`.`1`.CalendarDate
        public var rebuild: Int

        // swift-linter:disable:next raw concept
        // REASON: the text this type is the parser of, Sparkle's `yyyyMMdd` or `yyyyMMdd.yyyyMMdd` form; looked at Version.Semantic, which that form is not.
        public init?(version: String) {
            var parts = version.split(separator: ".", omittingEmptySubsequences: false)
            var rebuild = 0
            if parts.count > 1, let last = parts.last, last.utf8.count < 8 {
                guard let count = Self.count(last) else { return nil }
                rebuild = count
                parts.removeLast()
            }
            guard parts.count == 1 || parts.count == 2,
                let first = parts.first,
                let last = parts.last,
                let features = ISO.`8601`.`1`.CalendarDate(basic: first),
                let release = ISO.`8601`.`1`.CalendarDate(basic: last),
                features <= release
            else { return nil }
            self.features = features
            self.release = release
            self.rebuild = rebuild
        }

        public init(released instant: Time.Instant) {
            do throws(ISO.`8601`.`1`.DateTime.Error) {
                features = try ISO.`8601`.`1`.DateTime(instant).date
            } catch {
                preconditionFailure("\(instant) has no four-digit year")
            }
            release = features
            rebuild = 0
        }
    }
}

extension Licensing.Build: Comparable {
    public static func < (lhs: Self, rhs: Self) -> Bool {
        (lhs.features, lhs.release, lhs.rebuild) < (rhs.features, rhs.release, rhs.rebuild)
    }
}

extension Licensing.Build: CustomStringConvertible {
    public var description: String {
        let days = features == release ? [features] : [features, release]
        let digits = days.map(\.basic).joined(separator: ".")
        return rebuild > 0 ? "\(digits).\(rebuild)" : digits
    }
}

extension Licensing.Build {
    static func count(_ digits: Substring) -> Int? {
        guard let first = digits.utf8.first, first != UInt8(ascii: "0"),
            digits.utf8.allSatisfy({ (UInt8(ascii: "0")...UInt8(ascii: "9")).contains($0) })
        else { return nil }
        return Int(digits)
    }
}
