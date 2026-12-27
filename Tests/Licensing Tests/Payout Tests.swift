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
}
