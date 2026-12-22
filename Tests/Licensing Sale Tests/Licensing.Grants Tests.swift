import Cardinal
import ISO_4217
import Licensing
import Licensing_SQL
import Licensing_Schema
import Licensing_Store
import SQLite
import SQLite_SQL
import Testing
import Time

@Suite struct `Licensing.Grants Tests` {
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

    @Test(.timeLimit(.minutes(1))) func `a holder has every licence the newest first, and is entitled to the live ones`() async throws {
        let grants = try await Self.grants()
        _ = try await grants.record(grant: Self.grant("a", since: 100))
        _ = try await grants.record(grant: Self.grant("c", since: 300, test: true))
        _ = try await grants.record(grant: Self.grant("b", since: 200))
        #expect(try await grants.held(holder: "buyer@example.com").map(\.payment) == ["c", "b", "a"])
        #expect(try await grants.entitled(holder: "buyer@example.com").map(\.payment) == ["b", "a"])
    }

    @Test(.timeLimit(.minutes(1))) func `the licences that lapse come the soonest first, and one without an end never does`() async throws {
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

    @Test(.timeLimit(.minutes(1))) func `receipts and refunds carry the dependencies of the licence they paid, or none`() async throws {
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
            reminded: nil
        )
        #expect(Licensing.Grant(record).term == .once)
    }

    @Test(.timeLimit(.minutes(1))) func `a database without the schema is unavailable`() async throws {
        let grants = Licensing.Grants(try SQLite.Database())
        await #expect(throws: Licensing.Unavailable.self) {
            try await grants.grant(payment: "a")
        }
    }
}
