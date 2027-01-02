import Cardinal
import Licensing
import Licensing_Sale
import Licensing_Schema
import Licensing_Store
import Licensing_Test_Support
import SQLite
import SQLite_SQL
import Standard_Library_Extensions_Test_Support
import Testing
import Time

@Suite struct `Licensing.Metering Tests` {
    static let day = Licensing.Usage.Day(containing: at(1_800_000_000))

    static func at(_ seconds: Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: seconds) }

    actor Acts {
        var started: [Swift.String] = []
        var ended: [Swift.String] = []
        var failing = false
        func start(_ subscription: Licensing.Subscription) throws(Licensing.Unavailable) {
            if failing { throw Licensing.Unavailable() }
            started.append(subscription.id)
        }
        func end(_ subscription: Licensing.Subscription) throws(Licensing.Unavailable) {
            if failing { throw Licensing.Unavailable() }
            ended.append(subscription.id)
        }
        func fail(_ failing: Bool) { self.failing = failing }
    }

    actor Asked {
        var offers: [Licensing.Subscription.Offer] = []
        var readings: [Licensing.Meter.Reading] = []
        var down = false
        func open(_ offer: Licensing.Subscription.Offer) throws(Licensing.Checkout.Failure) -> Swift.String {
            guard offer.paid.hasPrefix("https://") else { throw .unavailable(0) }
            offers.append(offer)
            return "https://pay.example/subscribe/" + offer.holder
        }
        func report(_ reading: Licensing.Meter.Reading) throws(Licensing.Checkout.Failure) {
            readings.append(reading)
            if down { throw .unavailable(503) }
        }
        func manage(_ customer: Swift.String) throws(Licensing.Checkout.Failure) -> Swift.String {
            if down { throw .unavailable(503) }
            return "https://pay.example/manage/" + customer
        }
        func fail(_ down: Bool) { self.down = down }
    }

    static func event(_ delivery: Licensing.Checkout.Delivery) throws(Licensing.Checkout.Failure) -> Licensing.Meter.Event {
        guard delivery.signature != nil else { throw .forged }
        let words = String(decoding: delivery.body, as: UTF8.self).split(separator: " ").map(String.init)
        let moment = delivery.moment
        switch (words.first, words.last) {
        case ("start", let id?):
            return .started(.init(id: id, holder: "account-7", customer: "cus_1", price: "price_1", since: moment, test: true))

        case ("end", let id?):
            return .ended(.init(id: id, holder: "account-7", customer: "cus_1", price: "price_1", since: moment, test: true, until: moment))

        case ("other", _):
            return .other

        default:
            throw .malformed
        }
    }

    static func metering(acts: Acts = Acts(), asked: Asked = Asked()) async throws -> Licensing.Metering {
        try await metering(acts: acts, asked: asked, over: SQLite.Database())
    }

    static func metering(acts: Acts = Acts(), asked: Asked = Asked(), over database: SQLite.Database) async throws -> Licensing.Metering {
        try await Licensing.Schema.migrate(database)
        return Licensing.Metering(
            subscriptions: Licensing.Subscriptions(database),
            meter: Licensing.Meter(
                open: { input throws(Licensing.Checkout.Failure) in try await asked.open(input.offer) },
                report: { input throws(Licensing.Checkout.Failure) in try await asked.report(input.reading) },
                manage: { input throws(Licensing.Checkout.Failure) in try await asked.manage(input.customer) },
                read: { input throws(Licensing.Checkout.Failure) in try event(input.delivery) }
            ),
            price: "price_1",
            event: "units",
            started: { subscription throws(Licensing.Unavailable) in try await acts.start(subscription) },
            ended: { subscription throws(Licensing.Unavailable) in try await acts.end(subscription) }
        )
    }

    static func delivery(_ words: String, at moment: Int64 = 1_800_000_000, signature: String? = "signed") -> Licensing.Checkout.Delivery {
        .init(body: Array(words.utf8), signature: signature, moment: at(moment))
    }

    @Test(.hang) func `the page to subscribe is asked of the meter for the price and the account, and only without a running subscription`() async throws {
        let asked = Asked()
        let metering = try await Self.metering(asked: asked)
        let page = try await metering.open(holder: "account-7", paid: "https://example.com/subscribed", left: "https://example.com/account")
        #expect(page == "https://pay.example/subscribe/account-7")
        #expect(await asked.offers == [.init(holder: "account-7", price: "price_1", paid: "https://example.com/subscribed", left: "https://example.com/account")])

        _ = try await metering.receive(Self.delivery("start sub_1"))
        await #expect(throws: Licensing.Metering.Failure.subscribed) {
            try await metering.open(holder: "account-7", paid: "https://example.com/subscribed", left: "https://example.com/account")
        }
        await #expect(throws: Licensing.Metering.Failure.unavailable) { try await metering.open(holder: "account-8", paid: "no address", left: "") }
    }

    @Test(.hang) func `a start is acted on once however often it is reported, and an act that failed runs again`() async throws {
        let acts = Acts()
        let metering = try await Self.metering(acts: acts)
        #expect(try await metering.running(holder: "account-7") == nil)
        await acts.fail(true)
        await #expect(throws: Licensing.Metering.Failure.unavailable) { try await metering.receive(Self.delivery("start sub_1")) }
        await acts.fail(false)
        let expected = Licensing.Subscription(id: "sub_1", holder: "account-7", customer: "cus_1", price: "price_1", since: Self.at(1_800_000_000), test: true, opened: Self.at(1_800_000_050))
        #expect(try await metering.receive(Self.delivery("start sub_1", at: 1_800_000_050)) == .started(expected))
        #expect(try await metering.receive(Self.delivery("start sub_1", at: 1_800_000_100)) == .known(expected))
        #expect(await acts.started == ["sub_1"])
        #expect(try await metering.running(holder: "account-7") == expected)
        #expect(try await metering.running(holder: "account-8") == nil)
    }

    @Test(.hang) func `an end is acted on once, the account has no running subscription after it, and a late start starts nothing`() async throws {
        let acts = Acts()
        let metering = try await Self.metering(acts: acts)
        _ = try await metering.receive(Self.delivery("start sub_1"))
        guard case .ended(let ended) = try await metering.receive(Self.delivery("end sub_1", at: 1_800_000_500)) else {
            Issue.record("not ended")
            return
        }
        #expect(ended.until == Self.at(1_800_000_500))
        #expect(ended.closed == Self.at(1_800_000_500))
        #expect(try await metering.receive(Self.delivery("end sub_1", at: 1_800_000_600)) == .known(ended))
        #expect(try await metering.running(holder: "account-7") == nil)

        guard case .ended = try await metering.receive(Self.delivery("end sub_2", at: 1_800_000_700)) else {
            Issue.record("an end before its start is not kept")
            return
        }
        guard case .known = try await metering.receive(Self.delivery("start sub_2", at: 1_800_000_800)) else {
            Issue.record("a start after its end started")
            return
        }
        #expect(await acts.started == ["sub_1"])
        #expect(await acts.ended == ["sub_1", "sub_2"])
        #expect(try await metering.open(holder: "account-7", paid: "https://example.com/a", left: "https://example.com/b").hasPrefix("https://"))
    }

    @Test(.hang) func `a delivery the meter refuses, cannot read or does not know changes nothing`() async throws {
        let acts = Acts()
        let metering = try await Self.metering(acts: acts)
        await #expect(throws: Licensing.Metering.Failure.forged) { try await metering.receive(Self.delivery("start sub_1", signature: nil)) }
        await #expect(throws: Licensing.Metering.Failure.malformed) { try await metering.receive(Self.delivery("no event")) }
        #expect(try await metering.receive(Self.delivery("other")) == .ignored)
        #expect(await acts.started.isEmpty)
        #expect(try await metering.running(holder: "account-7") == nil)
    }

    @Test(.hang) func `the units of an account over a day reach the meter once, with the first units reported`() async throws {
        let asked = Asked()
        let metering = try await Self.metering(asked: asked)
        let usage = Licensing.Usage(holder: "account-7", day: Self.day, units: 42)
        await #expect(throws: Licensing.Metering.Failure.unsubscribed) { try await metering.report(usage, at: Self.at(1_800_090_000)) }
        _ = try await metering.receive(Self.delivery("start sub_1"))

        #expect(try await metering.report(usage, at: Self.at(1_800_090_000)))
        #expect(try await metering.report(usage, at: Self.at(1_800_090_100)) == false)
        #expect(try await metering.report(.init(holder: "account-7", day: Self.day, units: 50), at: Self.at(1_800_200_000)) == false)
        #expect(
            await asked.readings == [
                .init(event: "units", customer: "cus_1", units: 42, identifier: "sub_1-\(Self.day.number)", moment: Self.at(1_800_090_000))
            ]
        )

        let next = Licensing.Usage.Day(containing: Self.at(1_800_000_000 + 86_400))
        #expect(try await metering.report(.init(holder: "account-7", day: next, units: 0), at: Self.at(1_800_180_000)))
        #expect(try await metering.report(.init(holder: "account-7", day: next, units: 9), at: Self.at(1_800_180_100)) == false)
        #expect(await asked.readings.map(\.units) == [42, 0])
    }

    @Test(.hang) func `the running subscriptions at the metered price are listed, and an ended one is not`() async throws {
        let metering = try await Self.metering()
        _ = try await metering.receive(Self.delivery("start sub_1"))
        #expect(try await metering.subscribed(after: nil, limit: 10).subscriptions.map(\.id) == ["sub_1"])
        #expect(try await metering.subscribed(after: "sub_1", limit: 10).subscriptions.isEmpty)
        _ = try await metering.receive(Self.delivery("end sub_1", at: 1_800_000_500))
        #expect(try await metering.subscribed(after: nil, limit: 10).subscriptions.isEmpty)
    }

    @Test(.hang) func `a day the meter did not take is sent again under the same identifier, with the units first reported`() async throws {
        let asked = Asked()
        let metering = try await Self.metering(asked: asked)
        _ = try await metering.receive(Self.delivery("start sub_1"))
        await asked.fail(true)
        await #expect(throws: Licensing.Metering.Failure.unavailable) {
            try await metering.report(.init(holder: "account-7", day: Self.day, units: 42), at: Self.at(1_800_090_000))
        }
        await asked.fail(false)
        #expect(try await metering.report(.init(holder: "account-7", day: Self.day, units: 43), at: Self.at(1_800_090_500)))
        let readings = await asked.readings
        #expect(readings.map(\.identifier) == ["sub_1-\(Self.day.number)", "sub_1-\(Self.day.number)"])
        #expect(readings.map(\.units) == [42, 42])
    }

    @Test(.hang) func `the customer of an account's newest subscription reaches the page to manage it`() async throws {
        let metering = try await Self.metering()
        await #expect(throws: Licensing.Metering.Failure.unsubscribed) { try await metering.manage(holder: "account-7", back: "https://example.com/account") }
        _ = try await metering.receive(Self.delivery("start sub_1"))
        #expect(try await metering.manage(holder: "account-7", back: "https://example.com/account") == "https://pay.example/manage/cus_1")
    }

    @Test func `a day is the UTC day that holds a moment`() {
        #expect(Licensing.Usage.Day(containing: Self.at(0)).number == 0)
        #expect(Licensing.Usage.Day(containing: Self.at(86_399)).number == 0)
        #expect(Licensing.Usage.Day(containing: Self.at(86_400)).number == 1)
        #expect(Licensing.Usage.Day(containing: Self.at(-1)).number == -1)
    }

    @Test func `an account cannot be managed while the meter or the store does not answer`() async throws {
        let (asked, database) = (Asked(), try SQLite.Database())
        let metering = try await Self.metering(asked: asked, over: database)
        _ = try await metering.receive(Self.delivery("start sub_1"))
        await asked.fail(true)
        await #expect(throws: Licensing.Metering.Failure.unavailable) { try await metering.manage(holder: "account-7", back: "https://example.com/account") }
        await asked.fail(false)
        try await database.spoil(with: "DROP TABLE \"subscriptions\"")
        await #expect(throws: Licensing.Metering.Failure.unavailable) { try await metering.manage(holder: "account-7", back: "https://example.com/account") }
        await #expect(throws: Licensing.Metering.Failure.unavailable) { try await metering.running(holder: "account-7") }
    }

    @Test(arguments: [
        ("DROP TABLE \"usage\"", 0), ("CREATE TRIGGER \"full\" BEFORE UPDATE ON \"usage\" BEGIN SELECT RAISE(ABORT, 'full'); END", 1),
    ])
    func `a day the store cannot keep or mark as sent is not reported as sent`(fault: String, readings: Int) async throws {
        let (asked, database) = (Asked(), try SQLite.Database())
        let metering = try await Self.metering(asked: asked, over: database)
        _ = try await metering.receive(Self.delivery("start sub_1"))
        try await database.spoil(with: fault)
        await #expect(throws: Licensing.Metering.Failure.unavailable) {
            try await metering.report(.init(holder: "account-7", day: Self.day, units: 42), at: Self.at(1_800_090_000))
        }
        #expect(await asked.readings.count == readings)
    }
}

extension `Licensing.Metering Tests` {
    @Test(.hang) func `a meter refuses a delivery with another signature`() async throws {
        let metering = try await `Licensing.Metering Tests`.metering()
        let delivery = `Licensing.Metering Tests`.delivery("other", signature: nil)
        #expect(await Licensing.Laws.refuses(forged: delivery, meter: metering.meter))
    }
}
