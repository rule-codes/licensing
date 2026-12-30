public import Cardinal
public import Time

extension Licensing {
    public struct Trial: Equatable, Sendable {
        public var start: Time.Instant
        public var seen: Time.Instant
        public var used: Cardinal
        public var day: Int64?

        public init(start: Time.Instant, seen: Time.Instant, used: Cardinal = .zero, day: Int64? = nil) {
            self.start = start
            self.seen = seen
            self.used = used
            self.day = day
        }

        init?(text: String) {
            let fields = text.split(whereSeparator: { $0.isWhitespace }).map { Self.seconds($0) }
            guard [1, 2, 4].contains(fields.count), let first = fields.first, let start = first, let seen = fields.count == 1 ? start : fields[1],
                [start, seen].allSatisfy({ $0 > 1_577_836_800 && $0 < 4_102_444_800 }), start <= seen
            else { return nil }
            var used = Cardinal.zero
            var day: Int64?
            if fields.count == 4 {
                guard let count = fields[2], let last = fields[3], count <= 3_650,
                    last > 1_577_836_800 / 86_400, last < 4_102_444_800 / 86_400
                else { return nil }
                used = Cardinal(UInt(clamping: count))
                day = last
            }
            self.init(start: Time.Instant(secondsSinceUnixEpoch: start), seen: Time.Instant(secondsSinceUnixEpoch: seen), used: used, day: day)
        }
    }
}

extension Licensing.Trial {
    public static func reconcile(_ records: [String?], now: Time.Instant) -> Self {
        let kept = records.compactMap { $0.flatMap(Self.init(text:)) }.filter { $0.start <= now }
        guard let start = kept.lazy.map({ $0.start }).min() else { return Self(start: now, seen: now) }
        return Self(
            start: start,
            seen: kept.lazy.map({ $0.seen }).reduce(now, max),
            used: kept.lazy.map({ $0.used }).reduce(.zero, max),
            day: kept.lazy.compactMap({ $0.day }).max()
        )
    }

    static func seconds(_ field: Substring) -> Int64? {
        let parts = field.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...2).contains(parts.count), parts.allSatisfy({ !$0.isEmpty && $0.allSatisfy({ $0.isASCII }) && $0.allSatisfy({ $0.isNumber }) })
        else { return nil }
        return Int64(parts[0])
    }

    static func start(_ trial: Self, at now: Time.Instant) -> Time.Instant {
        let start = Int128(trial.start.seconds)
        let seen = Int128(trial.seen.seconds)
        return Time.Instant(secondsSinceUnixEpoch: Int64(clamping: min(start, Int128(now.seconds) &+ start &- seen)))
    }

    public func start(at now: Time.Instant) -> Time.Instant {
        Self.start(self, at: now)
    }

    public static func day(_ now: Time.Instant, offset: Int64) -> Int64 {
        let seconds = Int128(now.seconds) &+ Int128(offset)
        return Int64(clamping: (seconds >= 0 ? seconds : seconds &- 86_399) / 86_400)
    }

    static func using(_ trial: Self, on day: Int64) -> Self {
        guard day > (trial.day ?? .min) else { return trial }
        var trial = trial
        trial.used = trial.used.add.saturating(.one)
        trial.day = day
        return trial
    }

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

extension Licensing.Trial: Swift.Hashable {}
