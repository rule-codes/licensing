import Licensing
import Licensing_Schema
import Licensing_Store
import SQLite
import SQLite_SQL
import Testing
import Time

@Suite struct `Licensing.Subscriptions Tests` {
    static func at(_ seconds: Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: seconds) }

    static func database() async throws -> SQLite.Database {
        let database = try SQLite.Database()
        try await Licensing.Schema.migrate(database)
        return database
    }

    static func subscription(_ id: String, since: Int64 = 100, until: Int64? = nil) -> Licensing.Subscription {
        .init(id: id, holder: "buyer@example.com", customer: "cus_1", price: "price_1", since: at(since), test: false, until: until.map(at))
    }

    @Test func `a subscription is started once, ended once, opened and closed`() async throws {
        let subscriptions = Licensing.Subscriptions(try await Self.database())
        let first = Self.subscription("s")
        #expect(try await subscriptions.started(subscription: first) == first)
        #expect(try await subscriptions.started(subscription: Self.subscription("s", since: 500)) == first)
        #expect(try await subscriptions.ended(subscription: Self.subscription("s")).until == nil)
        #expect(try await subscriptions.ended(subscription: Self.subscription("s", until: 800)).until == Self.at(800))
        #expect(try await subscriptions.ended(subscription: Self.subscription("s", until: 900)).until == Self.at(800))
        let late = Self.subscription("t", since: 300, until: 400)
        #expect(try await subscriptions.ended(subscription: late) == late)

        try await subscriptions.opened(id: "s", moment: Self.at(110))
        try await subscriptions.closed(id: "s", moment: Self.at(120))
        let held = try await subscriptions.held(holder: "buyer@example.com")
        #expect(held.map(\.id) == ["t", "s"])
        #expect(held.map(\.opened) == [nil, Self.at(110)])
        #expect(held.map(\.closed) == [nil, Self.at(120)])
    }

    @Test func `a usage report is kept once for a day and marked sent`() async throws {
        let subscriptions = Licensing.Subscriptions(try await Self.database())
        let day = Licensing.Usage.Day(containing: Self.at(86_400))
        let report = Licensing.Usage.Report(usage: .init(holder: "buyer@example.com", day: day, units: 3), subscription: "s", customer: "cus_1")
        #expect(try await subscriptions.kept(report: report) == report)
        let again = Licensing.Usage.Report(usage: .init(holder: "buyer@example.com", day: day, units: 9), subscription: "s", customer: "cus_1")
        #expect(try await subscriptions.kept(report: again) == report)
        try await subscriptions.sent(holder: "buyer@example.com", day: day, moment: Self.at(90_000))
        #expect(try await subscriptions.kept(report: again).sent == Self.at(90_000))
    }

    @Test func `every subscription operation is unavailable over a database without the schema`() async throws {
        let subscriptions = Licensing.Subscriptions(try SQLite.Database())
        let moment = Self.at(100)
        let day = Licensing.Usage.Day(containing: moment)
        let report = Licensing.Usage.Report(usage: .init(holder: "h", day: day, units: 1), subscription: "s", customer: "c")
        let calls: [@Sendable () async throws -> Void] = [
            { _ = try await subscriptions.started(subscription: Self.subscription("s")) },
            { _ = try await subscriptions.ended(subscription: Self.subscription("s")) },
            { try await subscriptions.opened(id: "s", moment: moment) },
            { try await subscriptions.closed(id: "s", moment: moment) },
            { _ = try await subscriptions.held(holder: "h") },
            { _ = try await subscriptions.kept(report: report) },
            { try await subscriptions.sent(holder: "h", day: day, moment: moment) },
        ]
        for call in calls {
            await #expect(throws: Licensing.Unavailable.self) { try await call() }
        }
    }
}
