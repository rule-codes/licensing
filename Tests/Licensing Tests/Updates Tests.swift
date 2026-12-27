import ISO_8601_1
import Licensing
import Testing
import Time

@Suite struct `Updates Tests` {
    static let bought = Time.Instant(secondsSinceUnixEpoch: 1_793_318_400)
    static let license = licensed(product: "ledger", email: Licensing.Email("buyer@example.org"), purchase: "cs_live_1", at: bought)
    static let day: Int64 = 86_400

    static func at(_ seconds: Int64) -> Time.Instant {
        Time.Instant(secondsSinceUnixEpoch: bought.seconds + seconds)
    }

    @Test func `updates last through their last day, and have ended the day after`() {
        let last = ISO.`8601`.`1`.CalendarDate(extended: "2027-10-30")!
        #expect(Self.license.updates(at: Self.bought) == .until(last))
        #expect(Self.license.updates(at: Self.at(365 * Self.day + Self.day - 1)) == .until(last))
        #expect(Self.license.updates(at: Self.at(366 * Self.day)) == .ended(last))
        #expect(Self.license.updates(at: Self.at(366 * Self.day)).ended)
        #expect(!Self.license.updates(at: Self.bought).ended)
    }

    @Test func `only a licensed app has updates to end; the license keeps working after they did`() {
        let late = Self.at(400 * Self.day)
        #expect(Licensing.Status.licensed(Self.license).updates(at: late)?.ended == true)
        #expect(Licensing.Status.licensed(Self.license).allowed)
        #expect(Licensing.Status.trial(daysLeft: 3).updates(at: late) == nil)
        #expect(Licensing.Status.expired(nil).updates(at: late) == nil)
    }

    @Test func `at a moment outside the years of four digits, updates have not ended before them and have ended after them`() {
        let last = ISO.`8601`.`1`.CalendarDate(extended: "2027-10-30")!
        #expect(Self.license.updates(at: Time.Instant(secondsSinceUnixEpoch: .min)) == .until(last))
        #expect(Self.license.updates(at: Time.Instant(secondsSinceUnixEpoch: .max)) == .ended(last))
    }
}
