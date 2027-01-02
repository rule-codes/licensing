import Cardinal
import Licensing
import Licensing_Test_Support
import Testing
import Time

@Suite struct `Trial Tests` {
    static let start = Time.Instant(secondsSinceUnixEpoch: 1_793_318_400)
    static let day: Swift.Duration = .seconds(86_400)

    @Test func `setting the clock back never gives back trial days`() throws {
        let configuration = try `Status Tests`.configuration
        let kept = Licensing.Trial(start: Self.start, seen: Self.start + Self.day * 30).text
        let trial = Licensing.Trial.reconcile([kept, nil], now: Self.start)
        let status = Licensing.Status(configuration, key: nil, trialStart: trial.start(at: Self.start), now: Self.start)
        #expect(status == .expired(nil))
    }

    @Test func `the latest time seen moves forward and never back`() {
        let kept = Licensing.Trial(start: Self.start, seen: Self.start + Self.day * 5).text
        #expect(Licensing.Trial.reconcile([kept], now: Self.start + Self.day * 7).seen == Self.start + Self.day * 7)
        #expect(Licensing.Trial.reconcile([kept], now: Self.start + Self.day * 2).seen == Self.start + Self.day * 5)
    }

    @Test func `losing one record keeps the other's start, and the earliest start wins`() {
        let early = Licensing.Trial(start: Self.start, seen: Self.start + Self.day).text
        let late = Licensing.Trial(start: Self.start + Self.day * 3, seen: Self.start + Self.day * 4).text
        let now = Self.start + Self.day * 5
        #expect(Licensing.Trial.reconcile([nil, early], now: now).start == Self.start)
        #expect(Licensing.Trial.reconcile([late, early], now: now) == Licensing.Trial(start: Self.start, seen: now))
        #expect(Licensing.Trial.reconcile(["\(Self.start.seconds).0"], now: now).start == Self.start)
    }

    @Test func `implausible records are ignored, and none at all begins the trial now`() {
        let now = Self.start + Self.day
        #expect(Licensing.Trial.reconcile(["nan", "1e300", "12", nil], now: now) == Licensing.Trial(start: now, seen: now))
    }

    @Test func `a record that starts in the future begins the trial now, and it runs out`() throws {
        let configuration = try `Status Tests`.configuration
        let future = Time.Instant(secondsSinceUnixEpoch: 4_070_908_800)
        let forged = Licensing.Trial(start: future, seen: future).text
        let trial = Licensing.Trial.reconcile([forged, forged], now: Self.start)
        #expect(trial == Licensing.Trial(start: Self.start, seen: Self.start))
        let later = Self.start + Self.day * 30
        let kept = Licensing.Trial.reconcile([trial.text, forged], now: later)
        let status = Licensing.Status(configuration, key: nil, trialStart: kept.start(at: later), now: later)
        #expect(status == .expired(nil))
    }

    @Test func `a trial of days of use lasts fourteen days of use, however far apart`() throws {
        let configuration = try `Status Tests`.configuration
        let first = Licensing.Trial.day(Self.start, offset: 0)
        var trial = Licensing.Trial(start: Self.start, seen: Self.start)
        #expect(Licensing.Status(configuration, key: nil, used: trial.used) == .trial(daysLeft: 13))
        for use in 0..<14 { trial = trial.using(first + Int64(use) * 10) }
        #expect(trial.used == 14)
        #expect(Licensing.Status(configuration, key: nil, used: trial.used) == .trial(daysLeft: 0))
        trial = trial.using(first + 300)
        #expect(Licensing.Status(configuration, key: nil, used: trial.used) == .expired(nil))
    }

    @Test func `a day of use counts once, and a day before the last one counted never does`() {
        let day = Licensing.Trial.day(Self.start, offset: 0)
        let trial = Licensing.Trial(start: Self.start, seen: Self.start).using(day).using(day).using(day - 3)
        #expect(trial.used == 1)
        #expect(trial.using(day + 1).used == 2)
    }

    @Test func `a day is a calendar day where the person is`() {
        let midnight = Self.start
        #expect(Licensing.Trial.day(midnight + .seconds(23 * 3_600), offset: 0) == Licensing.Trial.day(midnight, offset: 0))
        #expect(Licensing.Trial.day(midnight + .seconds(23 * 3_600), offset: 3_600) == Licensing.Trial.day(midnight, offset: 0) + 1)
        #expect(Licensing.Trial.day(midnight - .seconds(1), offset: -3_600) == Licensing.Trial.day(midnight, offset: 0) - 1)
    }

    @Test func `the days of use survive in the record, and the most counted wins`() {
        let day = Licensing.Trial.day(Self.start, offset: 0)
        let used = Licensing.Trial(start: Self.start, seen: Self.start, used: 5, day: day + 4)
        let fewer = Licensing.Trial(start: Self.start, seen: Self.start, used: 2, day: day + 1)
        let old = Licensing.Trial(start: Self.start, seen: Self.start).text
        let kept = Licensing.Trial.reconcile([fewer.text, used.text, old], now: Self.start + Self.day * 5)
        #expect(kept.used == 5)
        #expect(kept.day == day + 4)
        #expect(Licensing.Trial.reconcile([old], now: Self.start).used == 0)
        #expect(Licensing.Trial.reconcile(["\(Self.start.seconds) \(Self.start.seconds) 99999 \(day)"], now: Self.start).used == 0)
    }

    @Test func `a trial's start and day hold for any moments a clock can give`() {
        let first = Time.Instant(secondsSinceUnixEpoch: .min)
        let last = Time.Instant(secondsSinceUnixEpoch: .max)
        #expect(Licensing.Trial(start: first, seen: last).start(at: first) == first)
        #expect(Licensing.Trial(start: first, seen: first).start(at: last) == first)
        #expect(Licensing.Trial(start: last, seen: first).start(at: last) == last)
        #expect(Licensing.Trial(start: Self.start, seen: Self.start + Self.day * 2).start(at: Self.start + Self.day) == Self.start - Self.day)
        #expect(Licensing.Trial.day(last, offset: .max) == 213_503_982_334_601)
        #expect(Licensing.Trial.day(first, offset: .min) == -213_503_982_334_602)
        #expect(Licensing.Trial.day(first, offset: 0) == -106_751_991_167_301)
    }

    @Test func `a day of usage runs from midnight to midnight, before 1970 as well`() {
        let days: [(Int64, Int)] = [(0, 0), (86_399, 0), (86_400, 1), (-1, -1), (-86_400, -1), (-86_401, -2), (.max, 106_751_991_167_300), (.min, -106_751_991_167_301)]
        for (seconds, day) in days {
            #expect(Licensing.Usage.Day(containing: Time.Instant(secondsSinceUnixEpoch: seconds)).number == day)
        }
    }

    @Test func `the days are counted as before`() {
        for amount in amounts(Int(Int32.max)) {
            for seconds in [Int64(amount), -Int64(amount)] {
                let day = seconds >= 0 ? seconds / 86_400 : (seconds - 86_399) / 86_400
                #expect(Licensing.Trial.day(Time.Instant(secondsSinceUnixEpoch: seconds), offset: 0) == day)
            }
        }
    }

    @Test func `a record counts at most ten years of days, between 2020 and 2100`() {
        let now = Time.Instant(secondsSinceUnixEpoch: 4_102_444_800)
        func used(_ text: String) -> Cardinal { Licensing.Trial.reconcile([text], now: now).used }
        #expect(used("1600000000 1600000000 3650 20000") == 3_650)
        #expect(used("1600000000 1600000000 3651 20000") == 0)
        #expect(used("1600000000 1600000000 1 18263") == 1)
        #expect(used("1600000000 1600000000 1 18262") == 0)
        #expect(used("1600000000 1600000000 1 47481") == 1)
        #expect(used("1600000000 1600000000 1 47482") == 0)
        func start(_ text: String) -> Time.Instant { Licensing.Trial.reconcile([text], now: now).start }
        #expect(start("1577836801") == Time.Instant(secondsSinceUnixEpoch: 1_577_836_801))
        #expect(start("1577836800") == now)
        #expect(start("4102444799") == Time.Instant(secondsSinceUnixEpoch: 4_102_444_799))
        #expect(start("1600000001 1600000000") == now)
    }
}

extension `Trial Tests` {
    actor Kept {
        var key: String?
        var trial: Time.Instant?
        func store(_ key: String?) { self.key = key }
        func trial(_ now: Time.Instant) -> Time.Instant {
            let start = trial ?? now
            trial = start
            return start
        }
    }

    @Test func `a stored key is read back until it is dropped`() async throws {
        let kept = Kept()
        let keys = Licensing.Keys(
            { _ throws(Licensing.Keys.Unavailable) in await kept.key },
            store: { input throws(Licensing.Keys.Unavailable) in await kept.store(input.key) },
            trial: { input in await kept.trial(input.now) },
            activated: { _ in }
        )
        #expect(try await Licensing.Laws.keeps("key", in: keys))
    }
}
