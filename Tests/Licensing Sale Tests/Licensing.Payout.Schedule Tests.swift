import Cardinal
import Licensing
import Licensing_Sale
import Licensing_Schema
import Licensing_Store
import SQLite
import SQLite_SQL
import Testing
import Time

@Suite struct `Licensing.Payout.Schedule Tests` {
    typealias Sales = `Licensing.Sale Tests`

    static let january: Int64 = 1_798_761_600
    static let february: Int64 = 1_801_440_000
    static let april: Int64 = 1_806_537_600
    static let may: Int64 = 1_809_129_600
    static let year: Int64 = 1_830_297_600

    static func paying(at moment: Int64 = january + 100) async throws -> Licensing.Sale {
        let sale = try await Sales.sale(letters: Sales.Letters())
        _ = try await sale.receive(Sales.delivery("paid", at: moment))
        try await sale.grants.depends(payment: Sales.payment, dependencies: ["html"], moment: Sales.at(moment))
        _ = try await sale.receive(Sales.delivery("invoice", at: moment))
        _ = try await sale.receive(Sales.delivery("later", at: may + 100))
        return sale
    }

    static func closed(at moment: Int64, in sale: Licensing.Sale) async throws -> Licensing.Payout.Period {
        try await sale.grants.schedule(creator: Sales.ada).closed(at: Sales.at(moment))
    }

    @Test(arguments: [(Licensing.Payout.Rhythm.quarterly, april, [250_000] as [Cardinal]), (.yearly, year, [500_000])])
    func `a creator paid on invoice has a statement of the closed quarter or year`(
        rhythm: Licensing.Payout.Rhythm,
        ends: Int64,
        owed: [Cardinal]
    ) async throws {
        let sale = try await Self.paying()
        try await sale.grants.choose(creator: Sales.ada, rhythm: rhythm, moment: Sales.at(Self.february))
        let period = try await Self.closed(at: ends + 100, in: sale)
        #expect(period == .init(from: Sales.at(Self.january), until: Sales.at(ends)))
        #expect(try await Sales.owed(period, in: sale) == owed)
        let lines = try await Licensing.Sale.statement(for: Sales.ada, from: period.from, until: period.until, by: Sales.pool, mode: .test, in: sale)
        #expect(lines.map(\.receipt) == (rhythm == .quarterly ? ["in_1"] : ["in_1", "in_3"]))
    }

    @Test func `a monthly creator is paid for the month as before, and one who never chose is monthly`() async throws {
        let sale = try await Self.paying()
        #expect(try await sale.grants.schedule(creator: Sales.ada) == .init())
        let period = try await Self.closed(at: Self.february + 100, in: sale)
        #expect(period == Sales.january)
        let paid = try await Licensing.Sale.pay(Sales.ada, to: "acct_1", in: period, by: Sales.pool, mode: .test, over: Sales.payouts(Sales.Ledger()), in: sale)
        #expect(paid.map(\.payout.amount) == [250_000])
    }

    @Test func `an invoiced payout is recorded once, and the run does not pay it`() async throws {
        let sale = try await Self.paying()
        try await sale.grants.choose(creator: Sales.ada, rhythm: .quarterly, moment: Sales.at(Self.february))
        let quarter = Licensing.Payout.Period(from: Sales.at(Self.january), until: Sales.at(Self.april))
        let ledger = Sales.Ledger()
        for period in [Sales.january, quarter] {
            let run = try await Licensing.Sale.pay(Sales.ada, to: "acct_1", in: period, by: Sales.pool, mode: .test, over: Sales.payouts(ledger), in: sale)
            #expect(run.isEmpty)
        }
        #expect(await ledger.paid.isEmpty)
        func record(_ reference: String) async throws -> [Licensing.Payout.Paid] {
            try await Licensing.Sale.invoiced(Sales.ada, in: quarter, reference: reference, by: Sales.pool, mode: .test, at: Sales.at(Self.april + 100), in: sale)
        }
        let first = try await record("2027-001")
        #expect(first.map(\.payout.amount) == [250_000])
        #expect(try await record("2027-002").isEmpty)
        #expect(try await sale.grants.settled(payout: try #require(first.first?.payout)) == "2027-001")
    }

    @Test func `no invoice is recorded for a period that runs, or that is not the creator's`() async throws {
        let sale = try await Self.paying()
        func record(_ period: Licensing.Payout.Period, at moment: Int64) async throws -> [Licensing.Payout.Paid] {
            try await Licensing.Sale.invoiced(Sales.ada, in: period, reference: "2027-001", by: Sales.pool, mode: .test, at: Sales.at(moment), in: sale)
        }
        let quarter = Licensing.Payout.Period(from: Sales.at(Self.january), until: Sales.at(Self.april))
        await #expect(throws: Licensing.Payout.Invoice.Failure.uninvoiced) { try await record(Sales.january, at: Self.may) }
        try await sale.grants.choose(creator: Sales.ada, rhythm: .quarterly, moment: Sales.at(Self.february))
        await #expect(throws: Licensing.Payout.Invoice.Failure.unfinished) { try await record(quarter, at: Self.february) }
        await #expect(throws: Licensing.Payout.Invoice.Failure.uninvoiced) { try await record(Sales.january, at: Self.may) }
    }

    @Test func `after a payout a new rhythm starts at the next boundary of the longer one, so no time is paid twice or left out`() throws {
        let monthly = Licensing.Payout.Schedule()
        let quarterly = try monthly.choosing(.quarterly, at: Sales.at(Self.february + 100), paid: Sales.at(Self.february))
        #expect(quarterly == .init(rhythm: .quarterly, since: Sales.at(Self.april)))
        let held = Licensing.Payout.Schedule(changes: [quarterly])
        #expect(try held.period(of: Sales.at(Self.february)) == Sales.february)
        #expect(try held.period(of: Sales.at(Self.may)).from == Sales.at(Self.april))
        let back = try held.choosing(.monthly, at: Sales.at(Self.may), paid: Sales.at(Self.april))
        #expect(back == .init(rhythm: .monthly, since: Sales.at(1_814_400_000)))
    }

    @Test func `an invoice is recorded from the moment its period ends`() async throws {
        let sale = try await Self.paying()
        try await sale.grants.choose(creator: Sales.ada, rhythm: .quarterly, moment: Sales.at(Self.february))
        let quarter = Licensing.Payout.Period(from: Sales.at(Self.january), until: Sales.at(Self.april))
        let paid = try await Licensing.Sale.invoiced(Sales.ada, in: quarter, reference: "2027-001", by: Sales.pool, mode: .test, at: Sales.at(Self.april), in: sale)
        #expect(paid.map(\.payout.amount) == [250_000])
    }

    @Test func `a rhythm chosen before the last choice began takes its place`() async throws {
        let sale = try await Self.paying()
        try await sale.grants.choose(creator: Sales.ada, rhythm: .quarterly, moment: Sales.at(Self.february))
        try await sale.grants.choose(creator: Sales.ada, rhythm: .yearly, moment: Sales.at(Self.february))
        #expect(try await sale.grants.schedule(creator: Sales.ada).changes == [.init(rhythm: .yearly, since: Sales.at(0))])
    }

    @Test(arguments: ["rhythms", "receipts"]) func `no invoice is recorded while the store does not answer`(table: String) async throws {
        let database = try SQLite.Database()
        let sale = try await Sales.sale(letters: Sales.Letters(), over: database)
        try await sale.grants.choose(creator: Sales.ada, rhythm: .quarterly, moment: Sales.at(Self.february))
        try await database.spoil(with: "DROP TABLE \"\(table)\"")
        let quarter = Licensing.Payout.Period(from: Sales.at(Self.january), until: Sales.at(Self.april))
        await #expect(throws: Licensing.Payout.Invoice.Failure.unavailable) {
            try await Licensing.Sale.invoiced(Sales.ada, in: quarter, reference: "2027-001", by: Sales.pool, mode: .test, at: Sales.at(Self.may), in: sale)
        }
    }

    @Test func `no invoice is recorded for a period before the years of four digits`() async throws {
        let sale = try await Self.paying()
        let period = Licensing.Payout.Period(from: Sales.at(.min), until: Sales.at(Self.january))
        await #expect(throws: Licensing.Payout.Invoice.Failure.unavailable) {
            try await Licensing.Sale.invoiced(Sales.ada, in: period, reference: "2027-001", by: Sales.pool, mode: .test, at: Sales.at(Self.april), in: sale)
        }
    }
}
