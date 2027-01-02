import Cardinal
import ISO_4217
import Licensing
import Licensing_SQL
import Licensing_Schema
import Licensing_Store
import Licensing_Test_Support
import SQLite
import SQLite_SQL
import Standard_Library_Extensions_Test_Support
import Testing
import Time

@Suite struct `Licensing.Grants Tests` {
    static let ada = Licensing.Creator(rawValue: "ada")

    static func receipt(_ id: String) -> Licensing.Receipt {
        .init(id: id, payment: "a", subscription: nil, amount: 100, tax: 0, currency: .eur, moment: at(200), test: false, intent: "pi_" + id)
    }

    static func payout() -> Licensing.Payout {
        .init(creator: ada, period: .init(from: at(0), until: at(100)), currency: .eur, amount: 100, shares: [], test: false)
    }

    static func at(_ seconds: Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: seconds) }

    static func grant(_ payment: String, since: Int64, until: Int64? = nil, dependencies: [String] = [], test: Bool = false) -> Licensing.Grant {
        .init(
            number: payment,
            licensee: "Example B.V.",
            email: .init("buyer@example.com"),
            plan: "small",
            term: .yearly,
            amount: 0,
            currency: .eur,
            since: at(since),
            payment: payment,
            subscription: "sub_" + payment,
            test: test,
            until: until.map(at),
            dependencies: dependencies,
            holder: "buyer@example.com"
        )
    }

    static func grants() async throws -> Licensing.Grants {
        let database = try SQLite.Database()
        try await Licensing.Schema.migrate(database)
        return Licensing.Grants(database)
    }

    @Test(.hang) func `a holder has every licence the newest first, and is entitled to the live ones`() async throws {
        let grants = try await Self.grants()
        _ = try await grants.record(grant: Self.grant("a", since: 100))
        _ = try await grants.record(grant: Self.grant("c", since: 300, test: true))
        _ = try await grants.record(grant: Self.grant("b", since: 200))
        #expect(try await grants.held(holder: "buyer@example.com").map(\.payment) == ["c", "b", "a"])
        #expect(try await grants.entitled(holder: "buyer@example.com").map(\.payment) == ["b", "a"])
    }

    @Test(.hang) func `the licences that lapse come the soonest first, and one without an end never does`() async throws {
        let grants = try await Self.grants()
        _ = try await grants.record(grant: Self.grant("a", since: 100, until: 900))
        _ = try await grants.record(grant: Self.grant("b", since: 100, until: 800))
        _ = try await grants.record(grant: Self.grant("c", since: 100))
        _ = try await grants.record(grant: Self.grant("d", since: 100, until: 2_000))
        _ = try await grants.record(grant: Self.grant("e", since: 100, until: 700, test: true))
        #expect(try await grants.lapsing(before: Self.at(1_000)).map(\.payment) == ["b", "a"])
        try await grants.reminded(payment: "b", moment: Self.at(500))
        #expect(try await grants.lapsing(before: Self.at(1_000)).map(\.payment) == ["a"])
    }

    @Test(.hang) func `receipts and refunds carry the dependencies of the licence they paid, or none`() async throws {
        let grants = try await Self.grants()
        _ = try await grants.record(grant: Self.grant("a", since: 100, dependencies: ["html"]))
        for (id, payment, subscription, moment) in [("r2", nil, "sub_a", 300), ("r1", "a", nil, 200), ("r3", nil, nil, 400)] as [(String, String?, String?, Int64)] {
            let receipt = Licensing.Receipt(id: id, payment: payment, subscription: subscription, amount: 100, tax: 0, currency: .eur, moment: Self.at(moment), test: false)
            _ = try await grants.received(receipt: receipt)
        }
        for (id, receipt, moment) in [("f2", "r3", 600), ("f1", "r2", 500), ("f3", "unknown", 700)] as [(String, String, Int64)] {
            let refund = Licensing.Refund(id: id, receipt: receipt, amount: 10, currency: .eur, moment: Self.at(moment), test: false)
            _ = try await grants.refunded(refund: refund)
        }
        let receipts = try await grants.receipts(from: Self.at(0), until: Self.at(1_000))
        #expect(receipts.map(\.receipt.id) == ["r1", "r2", "r3"])
        #expect(receipts.map(\.dependencies) == [["html"], ["html"], []])
        #expect(try await grants.receipts(from: Self.at(300), until: Self.at(400)).map(\.receipt.id) == ["r2"])
        let refunds = try await grants.refunds(from: Self.at(0), until: Self.at(1_000))
        #expect(refunds.map(\.refund.id) == ["f1", "f2", "f3"])
        #expect(refunds.map(\.dependencies) == [["html"], [], []])
    }

    @Test func `a stored row with a term no one knows is read as once`() {
        let record = Licensing.Grant.Record(
            payment: "a",
            number: "a",
            licensee: "Example B.V.",
            email: .init("buyer@example.com"),
            plan: "small",
            term: "monthly",
            amount: 0,
            currency: .eur,
            since: Self.at(100),
            subscription: nil,
            test: false,
            scope: nil,
            until: nil,
            dependencies: "",
            mailed: nil,
            ended: nil,
            holder: nil,
            customer: nil,
            reminded: nil,
            registrant: nil
        )
        #expect(Licensing.Grant(record).term == .once)
    }

    @Test(.hang) func `a database without the schema is unavailable`() async throws {
        let grants = Licensing.Grants(try SQLite.Database())
        await #expect(throws: Licensing.Unavailable.self) {
            try await grants.grant(payment: "a")
        }
    }

    @Test func `a licence is recorded once, mailed, extended while free, reminded and ended`() async throws {
        let grants = try await Self.grants()
        #expect(try await grants.grant(payment: "a") == nil)
        let first = Self.grant("a", since: 100, until: 900)
        #expect(try await grants.record(grant: first) == first)
        #expect(try await grants.record(grant: Self.grant("a", since: 500)) == first)
        #expect(try await grants.grant(payment: "a") == first)

        try await grants.mailed(payment: "a", moment: Self.at(150))
        #expect(try await grants.grant(payment: "a")?.mailed == Self.at(150))

        try await grants.reminded(payment: "a", moment: Self.at(160))
        #expect(try await grants.grant(payment: "a")?.reminded == Self.at(160))
        let extended = try await grants.extended(payment: "a", until: Self.at(2_000))
        #expect(extended?.until == Self.at(2_000))
        #expect(extended?.reminded == nil)
        #expect(try await grants.grant(payment: "a")?.until == Self.at(2_000))
        #expect(try await grants.extended(payment: "none", until: Self.at(2_000)) == nil)

        #expect(try await grants.ended(subscription: "sub_a", moment: Self.at(700)) == 1)
        #expect(try await grants.grant(payment: "a")?.ended == Self.at(700))
        #expect(try await grants.ended(subscription: "sub_a", moment: Self.at(800)) == 0)
    }

    @Test func `a receipt and its refunds are kept once, and divided with their licence`() async throws {
        let grants = try await Self.grants()
        _ = try await grants.record(grant: Self.grant("a", since: 100))
        #expect(try await grants.received(receipt: Self.receipt("r")))
        #expect(try await grants.received(receipt: Self.receipt("r")) == false)
        #expect(try await grants.receipts(from: Self.at(0), until: Self.at(1_000)).map(\.divided) == [nil])

        try await grants.depends(payment: "a", dependencies: ["html"], moment: Self.at(400))
        #expect(try await grants.grant(payment: "a")?.dependencies == ["html"])
        let divided = try await grants.receipts(from: Self.at(300), until: Self.at(1_000))
        #expect(divided.map(\.divided) == [Self.at(400)])
        #expect(divided.map(\.dependencies) == [["html"]])

        #expect(try await grants.returned(intent: "pi_none", total: 10, moment: Self.at(500), test: false) == false)
        #expect(try await grants.returned(intent: "pi_r", total: 10, moment: Self.at(500), test: true) == false)
        #expect(try await grants.returned(intent: "pi_r", total: 10, moment: Self.at(500), test: false))
        #expect(try await grants.returned(intent: "pi_r", total: 10, moment: Self.at(600), test: false) == false)
        let refunds = try await grants.refunds(from: Self.at(0), until: Self.at(1_000))
        #expect(refunds.map(\.refund.amount) == [10])
        #expect(refunds.map(\.divided) == [Self.at(400)])
        #expect(try await grants.refunded(refund: refunds[0].refund) == false)
    }

    @Test func `a payout is settled once, and a rhythm is chosen`() async throws {
        let grants = try await Self.grants()
        #expect(try await grants.settled(payout: Self.payout()) == nil)
        try await grants.settle(payout: Self.payout(), reference: "first", moment: Self.at(200))
        try await grants.settle(payout: Self.payout(), reference: "second", moment: Self.at(300))
        #expect(try await grants.settled(payout: Self.payout()) == "first")

        #expect(try await grants.schedule(creator: Self.ada) == .init())
        try await grants.choose(creator: Self.ada, rhythm: .monthly, moment: Self.at(1_800_000_000))
        #expect(try await grants.schedule(creator: Self.ada) == .init())
        try await grants.choose(creator: Self.ada, rhythm: .quarterly, moment: Self.at(1_800_000_000))
        #expect(try await grants.schedule(creator: Self.ada).chosen == .quarterly)
    }

    @Test func `a rhythm that no calendar holds is refused and nothing is kept`() async throws {
        let grants = try await Self.grants()
        try await grants.choose(creator: Self.ada, rhythm: .quarterly, moment: Self.at(1_800_000_000))
        let held = try await grants.schedule(creator: Self.ada)
        await #expect(throws: Licensing.Unavailable.self) {
            try await grants.choose(creator: Self.ada, rhythm: .monthly, moment: Self.at(1 << 60))
        }
        #expect(try await grants.schedule(creator: Self.ada) == held)
    }

    @Test func `every grant operation is unavailable over a database without the schema`() async throws {
        let grants = Licensing.Grants(try SQLite.Database())
        let moment = Self.at(100)
        let grant = Self.grant("a", since: 100)
        let refund = Licensing.Refund(id: "f", receipt: "r", amount: 1, currency: .eur, moment: moment, test: false)
        let calls: [@Sendable () async throws -> Void] = [
            { _ = try await grants.record(grant: grant) },
            { _ = try await grants.grant(payment: "a") },
            { _ = try await grants.held(holder: "h") },
            { _ = try await grants.entitled(holder: "h") },
            { try await grants.mailed(payment: "a", moment: moment) },
            { try await grants.depends(payment: "a", dependencies: ["html"], moment: moment) },
            { _ = try await grants.received(receipt: Self.receipt("r")) },
            { _ = try await grants.receipts(from: moment, until: moment) },
            { _ = try await grants.extended(payment: "a", until: moment) },
            { _ = try await grants.lapsing(before: moment) },
            { try await grants.reminded(payment: "a", moment: moment) },
            { _ = try await grants.refunded(refund: refund) },
            { _ = try await grants.returned(intent: "i", total: 1, moment: moment, test: false) },
            { _ = try await grants.refunds(from: moment, until: moment) },
            { _ = try await grants.settled(payout: Self.payout()) },
            { try await grants.settle(payout: Self.payout(), reference: "x", moment: moment) },
            { _ = try await grants.schedule(creator: Self.ada) },
            { try await grants.choose(creator: Self.ada, rhythm: .quarterly, moment: moment) },
            { _ = try await grants.ended(subscription: "s", moment: moment) },
        ]
        for call in calls {
            await #expect(throws: Licensing.Unavailable.self) { try await call() }
        }
    }

    @Test func `an empty list, or one for a payment nobody made, divides nothing`() async throws {
        let grants = try await Self.grants()
        _ = try await grants.record(grant: Self.grant("a", since: 100))
        _ = try await grants.received(receipt: Self.receipt("in_1"))
        try await grants.depends(payment: "a", dependencies: [], moment: Self.at(300))
        try await grants.depends(payment: "nobody", dependencies: ["html"], moment: Self.at(300))
        #expect(try await grants.receipts(from: Self.at(0), until: Self.at(400)).map(\.divided) == [nil])
        #expect(try await grants.grant(payment: "nobody") == nil)
    }

    @Test func `a grant stored in no currency there is does not read`() async throws {
        let database = try SQLite.Database()
        try await Licensing.Schema.migrate(database)
        let grants = Licensing.Grants(database)
        _ = try await grants.record(grant: Self.grant("a", since: 100))
        try await database.spoil(with: "UPDATE \"grants\" SET \"currency\" = 'euros'")
        await #expect(throws: Licensing.Unavailable()) { try await grants.grant(payment: "a") }
    }
}

extension `Licensing.Grants Tests` {
    @Test(.hang) func `a grant is recorded once for a payment`() async throws {
        let grants = try await `Licensing.Grants Tests`.grants()
        #expect(try await Licensing.Laws.records(`Licensing.Grants Tests`.grant("a", since: 100), in: grants))
    }
}
