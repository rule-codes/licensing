import Cardinal
import ISO_4217
import ISO_8601_1
import Licensing
import Testing
import Time

@Suite struct `Payout Tests` {
    static let ada = Licensing.Creator(rawValue: "ada")
    static let grace = Licensing.Creator(rawValue: "grace")
    static let linus = Licensing.Creator(rawValue: "linus")

    static func at(_ seconds: Int64) -> Time.Instant { Time.Instant(secondsSinceUnixEpoch: seconds) }

    @Test func `a month runs from its first second up to the first second of the next, in UTC`() throws {
        let january = try Licensing.Payout.Period(ISO.`8601`.`1`.CalendarDate.Month(year: 2027, month: 1))
        #expect(january == .init(from: Self.at(1_798_761_600), until: Self.at(1_801_440_000)))
        #expect(try Licensing.Payout.Period.month(of: Self.at(1_800_000_000)) == january)
        #expect(try Licensing.Payout.Period.month(of: Self.at(1_801_440_000)).from == Self.at(1_801_440_000))
        #expect(try january.previous == .init(from: Self.at(1_796_083_200), until: Self.at(1_798_761_600)))
        #expect(try Licensing.Payout.Period(ISO.`8601`.`1`.CalendarDate.Month(year: 2024, month: 2)) == .init(from: Self.at(1_706_745_600), until: Self.at(1_709_251_200)))
    }

    @Test func `a schedule keeps its changes in the order they take effect, however they are given`() {
        let quarterly = Licensing.Payout.Schedule.Change(rhythm: .quarterly, since: Self.at(1_798_761_600))
        let yearly = Licensing.Payout.Schedule.Change(rhythm: .yearly, since: Self.at(1_830_297_600))
        let schedule = Licensing.Payout.Schedule(changes: [yearly, quarterly])

        #expect(schedule.changes == [quarterly, yearly])
        #expect(schedule.chosen == .yearly)
    }

    @Test func `a creator's shares make one payout per currency, and a currency with nothing pays nothing`() throws {
        let january = try Licensing.Payout.Period(ISO.`8601`.`1`.CalendarDate.Month(year: 2027, month: 1))
        let shares: [Licensing.Receipt.Share] = [
            .init(receipt: "in_1", currency: .eur, part: .init(package: "html", creator: Self.ada, amount: 100)),
            .init(receipt: "in_2", currency: .usd, part: .init(package: "html", creator: Self.ada, amount: 70)),
            .init(receipt: "in_3", currency: .eur, part: .init(package: "json", creator: Self.ada, amount: 25)),
            .init(receipt: "in_3", currency: .eur, part: .init(package: "json", creator: Self.grace, amount: 25)),
            .init(receipt: "in_4", currency: .gbp, part: .init(package: "json", creator: Self.ada, amount: 0)),
        ]
        let payouts = try Licensing.Payout.payouts(for: Self.ada, in: january, of: shares, mode: .test)

        #expect(payouts.map(\.currency) == [.eur, .usd])
        #expect(payouts.map(\.amount) == [125, 70])
        #expect(payouts[0].shares.map(\.receipt) == ["in_1", "in_3"])
        #expect(payouts[0].key == "payout-ada-1798761600-1801440000-eur-test")
        #expect(try Licensing.Payout.payouts(for: Self.linus, in: january, of: shares, mode: .test).isEmpty)
    }

    @Test func `shares or refunds that add up to more than any amount make no payout`() throws {
        let january = try Licensing.Payout.Period(ISO.`8601`.`1`.CalendarDate.Month(year: 2027, month: 1))
        let one = Licensing.Receipt.Share(receipt: "in_1", currency: .eur, part: .init(package: "html", creator: Self.ada, amount: 1))
        let most = Licensing.Receipt.Share(receipt: "in_2", currency: .eur, part: .init(package: "html", creator: Self.ada, amount: Cardinal(UInt.max)))

        #expect(try Licensing.Payout.payouts(for: Self.ada, in: january, of: [most], minus: [one]).map(\.amount) == [Cardinal(UInt.max - 1)])
        #expect(throws: Cardinal.Error.overflow) { try Licensing.Payout.payouts(for: Self.ada, in: january, of: [most, one]) }
        #expect(throws: Cardinal.Error.overflow) { try Licensing.Payout.payouts(for: Self.ada, in: january, of: [one], minus: [most, one]) }
    }

    @Test func `a period holds its moment before 1970 as well, and one that leaves the years of four digits is refused`() throws {
        #expect(try Licensing.Payout.Period(.quarterly, containing: Self.at(-1)) == .init(from: Self.at(-7_948_800), until: Self.at(0)))
        #expect(try Licensing.Payout.Period(.quarterly, containing: Self.at(-7_948_800)).from == Self.at(-7_948_800))
        #expect(try Licensing.Payout.Period(.monthly, containing: Self.at(1_796_083_200)) == .init(from: Self.at(1_796_083_200), until: Self.at(1_798_761_600)))
        for rhythm in Licensing.Payout.Rhythm.allCases {
            for seconds in [Int64.min, .max, 253_402_300_799] {
                #expect(throws: ISO.`8601`.`1`.CalendarDate.Error.self) { try Licensing.Payout.Period(rhythm, containing: Self.at(seconds)) }
            }
        }
        #expect(throws: ISO.`8601`.`1`.CalendarDate.Error.yearOutOfRange(10_000)) {
            try Licensing.Payout.Period(ISO.`8601`.`1`.CalendarDate.Month(year: 9_999, month: 12))
        }
        #expect(throws: ISO.`8601`.`1`.CalendarDate.Error.self) { try Licensing.Payout.Period(from: Self.at(.min), until: Self.at(0)).previous }
    }

    @Test func `the period closed last is the one before the running one`() throws {
        let schedule = Licensing.Payout.Schedule(changes: [.init(rhythm: .quarterly, since: Self.at(1_798_761_600))])
        #expect(try schedule.closed(at: Self.at(1_800_000_000)) == .init(from: Self.at(1_796_083_200), until: Self.at(1_798_761_600)))
        #expect(throws: ISO.`8601`.`1`.CalendarDate.Error.self) { try schedule.closed(at: Self.at(-62_167_219_200)) }
    }

    @Test func `a payout's key tells its creator, period, currency and mode`() throws {
        let share = Licensing.Receipt.Share(receipt: "in_1", currency: .usd, part: .init(package: "html", creator: Self.ada, amount: 5))
        let period = Licensing.Payout.Period(from: Self.at(1), until: Self.at(2))
        #expect(try Licensing.Payout.payouts(for: Self.ada, in: period, of: [share]).map(\.key) == ["payout-ada-1-2-usd"])
        #expect(try Licensing.Payout.payouts(for: Self.ada, in: period, of: [share], mode: .test).map(\.key) == ["payout-ada-1-2-usd-test"])
    }

    @Test func `a rhythm chosen at the first moment of a period holds from that moment`() throws {
        let january = Self.at(1_798_761_600)
        let schedule = Licensing.Payout.Schedule()
        #expect(try schedule.choosing(.quarterly, at: january, paid: nil) == .init(rhythm: .quarterly, since: Self.at(0)))
        #expect(try schedule.choosing(.quarterly, at: january, paid: january) == .init(rhythm: .quarterly, since: january))
        #expect(try schedule.choosing(.quarterly, at: Self.at(1_798_761_601), paid: january) == .init(rhythm: .quarterly, since: Self.at(1_806_537_600)))
    }

    @Test func `two redirections are one when their account, moment and mode are`() {
        let live = Licensing.Payout.Redirection(account: "acct_1", moment: Self.at(1), mode: .live)
        #expect(live == .init(account: "acct_1", moment: Self.at(1), mode: .live))
        #expect(live != .init(account: "acct_2", moment: Self.at(1), mode: .live))
        #expect(live != .init(account: "acct_1", moment: Self.at(2), mode: .live))
        #expect(live != .init(account: "acct_1", moment: Self.at(1), mode: .test))
    }
}
