import Licensing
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
}
