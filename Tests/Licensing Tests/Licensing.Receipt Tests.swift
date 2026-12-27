import Cardinal
import ISO_4217
import Licensing
import Testing
import Time

@Suite struct `Licensing.Receipt Tests` {
    static let ada = Licensing.Creator(rawValue: "ada")
    static let grace = Licensing.Creator(rawValue: "grace")
    static let linus = Licensing.Creator(rawValue: "linus")

    static let shared = Licensing.Pool(percent: 75, packages: [.init(name: "html", creators: [ada, grace])])

    static func sale(amount: Cardinal, tax: Cardinal = 0, fee: Cardinal, payment: String? = nil) -> Licensing.Receipt {
        Licensing.Receipt(id: "in_1", payment: payment, subscription: nil, amount: amount, tax: tax, fee: fee, currency: .eur, moment: Time.Instant(secondsSinceUnixEpoch: 0), test: true)
    }

    static func back(_ receipt: Licensing.Receipt, _ refunds: [Cardinal], in pool: Licensing.Pool) throws(Cardinal.Error) -> [Licensing.Creator?: Cardinal] {
        var earlier = Cardinal.zero
        var sums: [Licensing.Creator?: Cardinal] = [:]
        for refund in refunds {
            for part in try receipt.parts(returning: refund, after: earlier, over: ["html"], in: pool) {
                sums[part.creator] = try (sums[part.creator] ?? .zero).add.exact(part.amount)
            }
            earlier = try earlier.add.exact(refund)
        }
        return sums
    }

    @Test func `a full refund takes back what the sale credited, not the payment fee`() throws {
        let receipt = Self.sale(amount: 605_000, tax: 105_000, fee: 20_000)

        #expect(try Self.back(receipt, [500_000], in: Self.shared) == [Self.ada: 180_000, Self.grace: 180_000])
    }

    @Test func `partial refunds that add up to the whole take back what the sale credited`() throws {
        let receipt = Self.sale(amount: 605_000, tax: 105_000, fee: 20_000)

        #expect(try Self.back(receipt, [100_000], in: Self.shared) == [Self.ada: 36_000, Self.grace: 36_000])
        #expect(try Self.back(receipt, [100_000, 1, 399_999], in: Self.shared) == [Self.ada: 180_000, Self.grace: 180_000])
    }

    @Test func `rounding never takes back more than the sale credited`() throws {
        let pool = Licensing.Pool(percent: 50, packages: [.init(name: "html", creators: [Self.ada, Self.grace, Self.linus])])
        let receipt = Self.sale(amount: 1_000, fee: 34)
        let credited: [Licensing.Creator?: Cardinal] = [Self.ada: 161, Self.grace: 161, Self.linus: 161]

        #expect(try Self.back(receipt, [333, 333, 334], in: pool) == credited)
        #expect(try Self.back(receipt, [333, 333, 334, 500], in: pool) == credited)
        #expect(try Self.back(receipt, [1], in: pool) == [:])
    }

    @Test func `a sale credited over several years is taken back as the sum of its years`() throws {
        let pool = Licensing.Pool(percent: 50, packages: [.init(name: "html", creators: [Self.ada])], years: 3)
        let receipt = Self.sale(amount: 1_001, fee: 0, payment: "cs_1")

        #expect(try Self.back(receipt, [1_001], in: pool) == [Self.ada: 499])
    }

    static func returned(_ amount: Cardinal, tax: Cardinal = 0) -> Licensing.Refund {
        Licensing.Refund(id: "re_1", receipt: "in_1", amount: amount, tax: tax, currency: .eur, moment: Time.Instant(secondsSinceUnixEpoch: 0), test: true)
    }

    @Test func `a refund and those before it that add up to more than any amount are refused`() {
        let receipt = Self.sale(amount: 1_000, fee: 0)
        let most = Cardinal(UInt.max)

        #expect(throws: Cardinal.Error.overflow) { try receipt.parts(returning: 1, after: most, over: ["html"], in: Self.shared) }
        #expect(throws: Cardinal.Error.overflow) { try receipt.refund(returning: 1_000, after: [Self.returned(most), Self.returned(1)], at: receipt.moment) }
        #expect(throws: Cardinal.Error.overflow) { try receipt.refund(returning: 1_000, after: [Self.returned(0, tax: most), Self.returned(0, tax: 1)], at: receipt.moment) }
    }

    @Test func `shares that add up to more than any amount leave nothing decided as outstanding`() {
        let shares = [Cardinal(UInt.max), 1].map { Licensing.Receipt.Share(receipt: "in_1", currency: .eur, part: .init(package: "html", creator: Self.ada, amount: $0)) }

        #expect(throws: Cardinal.Error.overflow) { try Licensing.Receipt.Share.outstanding([], after: shares) }
    }

    @Test func `a sale over several years is counted a year apart, and what does not divide falls in the first`() throws {
        let pool = Licensing.Pool(percent: 50, packages: [], years: 3)
        let entries = try Self.sale(amount: 1_001, fee: 0, payment: "cs_1").entries(in: pool)
        #expect(entries.map(\.net) == [335, 333, 333])
        #expect(entries.map(\.moment.seconds) == [0, 31_536_000, 63_072_000])
        #expect(try Self.sale(amount: 1_001, fee: 1).entries(in: pool).map(\.net) == [1_000])
        #expect(try Self.sale(amount: .max, fee: 0, payment: "cs_1").entries(in: pool).map(\.net) == [6_148_914_691_236_517_205, 6_148_914_691_236_517_205, 6_148_914_691_236_517_205])
    }

    @Test func `years that end after the last moment a clock can give are refused`() {
        let receipt = Licensing.Receipt(id: "in_1", payment: "cs_1", subscription: nil, amount: 10, tax: 0, currency: .eur, moment: Time.Instant(secondsSinceUnixEpoch: .max - 31_536_000), test: true)
        #expect(throws: Never.self) { try receipt.entries(in: .init(percent: 50, packages: [], years: 2)) }
        #expect(throws: Cardinal.Error.overflow) { try receipt.entries(in: .init(percent: 50, packages: [], years: 3)) }
        #expect(throws: Cardinal.Error.overflow) { try receipt.entries(in: .init(percent: 50, packages: [], years: .max)) }
        #expect(throws: Cardinal.Error.overflow) { try receipt.entries(in: .init(percent: 50, packages: [], years: Cardinal(UInt(Int.max)))) }
    }

    @Test func `a refund of a large sale returns its share of the tax`() throws {
        let half = Cardinal(UInt.max / 2)
        let refund = try #require(try Self.sale(amount: .max, tax: half, fee: 0).refund(returning: half, after: [], at: Time.Instant(secondsSinceUnixEpoch: 9)))
        #expect(refund.id == "in_1:9223372036854775807")
        #expect(refund.amount == half)
        #expect(refund.tax == Cardinal(UInt.max / 4))
        #expect(refund.moment.seconds == 9)
        #expect(try Self.sale(amount: 0, fee: 0).refund(returning: 1, after: [], at: refund.moment) == nil)
        #expect(try Self.sale(amount: 10, fee: 0).refund(returning: 10, after: [Self.returned(10)], at: refund.moment) == nil)
    }

    @Test func `a refund returns the tax it returned before`() throws {
        var numbers = Numbers(state: 13)
        let moment = Time.Instant(secondsSinceUnixEpoch: 0)
        for amount in amounts(1_000_000_000) where amount > 0 {
            let tax = Int.random(in: 0...amount, using: &numbers)
            let total = Int.random(in: 1...amount, using: &numbers)
            let receipt = Licensing.Receipt(id: "in_1", payment: nil, subscription: nil, amount: Cardinal(UInt(amount)), tax: Cardinal(UInt(tax)), currency: .eur, moment: moment, test: true)
            #expect(try receipt.refund(returning: Cardinal(UInt(total)), after: [], at: moment)?.tax == Cardinal(UInt(tax * total / amount)))
        }
    }

    @Test func `a sale over several years is spread as before`() throws {
        for amount in amounts(.max) {
            let receipt = Licensing.Receipt(
                id: "in_1",
                payment: "cs_1",
                subscription: nil,
                amount: Cardinal(UInt(amount)),
                tax: 0,
                currency: .eur,
                moment: Time.Instant(secondsSinceUnixEpoch: 0),
                test: true
            )
            let part = amount / 7
            #expect(try receipt.entries(in: .init(percent: 50, packages: [], years: 7)).map(\.net) == [Cardinal(UInt(amount - part * 6))] + [Cardinal](repeating: Cardinal(UInt(part)), count: 6))
        }
    }

    @Test func `a sale that was all tax credited nothing to take back`() throws {
        #expect(try Self.back(Self.sale(amount: 100, tax: 100, fee: 0), [50], in: Self.shared) == [:])
    }

    @Test func `a refund of a sale over several years takes back each package's part once`() throws {
        let pool = Licensing.Pool(percent: 100, packages: [.init(name: "html", weight: 3, creators: [Self.ada]), .init(name: "json", creators: [Self.ada])], years: 2)
        let receipt = Self.sale(amount: 800, fee: 0, payment: "cs_1")
        #expect(
            try receipt.parts(returning: 800, after: 0, over: ["html", "json"], in: pool) == [
                .init(package: "html", creator: Self.ada, amount: 600),
                .init(package: "json", creator: Self.ada, amount: 200),
            ]
        )
    }
}
