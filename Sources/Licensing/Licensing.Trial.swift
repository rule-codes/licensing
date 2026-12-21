public import Time

extension Licensing {
    public struct Trial: Equatable, Sendable {
        public var start: Time.Instant
        public var seen: Time.Instant

        public init(start: Time.Instant, seen: Time.Instant) {
            self.start = start
            self.seen = seen
        }

        init?(text: String) {
            let fields = text.split(whereSeparator: \.isWhitespace).map { Self.seconds($0) }
            guard (1...2).contains(fields.count), let start = fields[0], let seen = fields.last.flatMap({ $0 }),
                [start, seen].allSatisfy({ $0 > 1_577_836_800 && $0 < 4_102_444_800 }), start <= seen
            else { return nil }
            self.init(start: Time.Instant(secondsSinceUnixEpoch: start), seen: Time.Instant(secondsSinceUnixEpoch: seen))
        }
    }
}

extension Licensing.Trial {
    public static func reconcile(_ records: [String?], now: Time.Instant) -> Self {
        let kept = records.compactMap { $0.flatMap(Self.init(text:)) }.filter { $0.start <= now }
        guard let start = kept.map(\.start).min() else { return Self(start: now, seen: now) }
        return Self(start: start, seen: max(kept.map(\.seen).max() ?? now, now))
    }

    static func seconds(_ field: Substring) -> Int64? {
        let parts = field.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...2).contains(parts.count), parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy(\.isASCII) && $0.allSatisfy(\.isNumber) })
        else { return nil }
        return Int64(parts[0])
    }

    static func start(_ trial: Self, at now: Time.Instant) -> Time.Instant {
        let elapsed = max(
            now.seconds - trial.start.seconds,
            trial.seen.seconds - trial.start.seconds
        )
        return Time.Instant(secondsSinceUnixEpoch: now.seconds - elapsed)
    }

    public func start(at now: Time.Instant) -> Time.Instant {
        Self.start(self, at: now)
    }

    public var text: String { String(self) }
}

extension String {
    init(_ trial: Licensing.Trial) {
        self = "\(trial.start.seconds) \(trial.seen.seconds)"
    }
}
