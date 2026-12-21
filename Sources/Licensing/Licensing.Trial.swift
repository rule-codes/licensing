public import Time

extension Licensing {
    public struct Trial: Equatable, Sendable {
        public var start: Time.Instant
        public var seen: Time.Instant
        /// The days of use counted so far.
        public var used: Int
        /// The last day counted, as a day number from `Licensing.Trial.day(_:offset:)`.
        public var day: Int64?

        public init(start: Time.Instant, seen: Time.Instant, used: Int = 0, day: Int64? = nil) {
            self.start = start
            self.seen = seen
            self.used = used
            self.day = day
        }

        init?(text: String) {
            let fields = text.split(whereSeparator: \.isWhitespace).map { Self.seconds($0) }
            guard [1, 2, 4].contains(fields.count), let start = fields[0], let seen = fields[min(1, fields.count - 1)],
                [start, seen].allSatisfy({ $0 > 1_577_836_800 && $0 < 4_102_444_800 }), start <= seen
            else { return nil }
            var used = 0
            var day: Int64?
            if fields.count == 4 {
                guard let count = fields[2], let last = fields[3], count <= 3_650,
                    last > 1_577_836_800 / 86_400, last < 4_102_444_800 / 86_400
                else { return nil }
                used = Int(count)
                day = last
            }
            self.init(start: Time.Instant(secondsSinceUnixEpoch: start), seen: Time.Instant(secondsSinceUnixEpoch: seen), used: used, day: day)
        }
    }
}

extension Licensing.Trial {
    public static func reconcile(_ records: [String?], now: Time.Instant) -> Self {
        let kept = records.compactMap { $0.flatMap(Self.init(text:)) }.filter { $0.start <= now }
        guard let start = kept.map(\.start).min() else { return Self(start: now, seen: now) }
        return Self(
            start: start,
            seen: max(kept.map(\.seen).max() ?? now, now),
            used: kept.map(\.used).max() ?? 0,
            day: kept.compactMap(\.day).max()
        )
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

    /// The day number of `now` where the clock is `offset` seconds ahead of UTC.
    public static func day(_ now: Time.Instant, offset: Int64) -> Int64 {
        let seconds = now.seconds + offset
        return seconds >= 0 ? seconds / 86_400 : (seconds - 86_399) / 86_400
    }

    static func using(_ trial: Self, on day: Int64) -> Self {
        guard day > (trial.day ?? .min) else { return trial }
        var trial = trial
        trial.used += 1
        trial.day = day
        return trial
    }

    /// The trial with `day` counted as a day of use. A day counts once, and a day before the last one counted never does.
    public func using(_ day: Int64) -> Self {
        Self.using(self, on: day)
    }

    public var text: String { String(self) }
}

extension String {
    init(_ trial: Licensing.Trial) {
        guard let day = trial.day else {
            self = "\(trial.start.seconds) \(trial.seen.seconds)"
            return
        }
        self = "\(trial.start.seconds) \(trial.seen.seconds) \(trial.used) \(day)"
    }
}
