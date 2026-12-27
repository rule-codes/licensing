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

    @Test func `the largest amount is divided without losing a unit`() throws {
        let most = Cardinal.max
        let parts = try Licensing.Pool.parts(of: most, over: ["html", "json"], in: .init(percent: 100, packages: [.init(name: "html", weight: 10, creators: [Self.ada, Self.grace])]))
        #expect(parts.map(\.creator) == [Self.ada, Self.grace, nil])
        #expect(try parts.map(\.amount).reduce(Cardinal.zero) { try $0.add.exact($1) } == most)
        #expect(parts[2].amount == Cardinal(UInt.max / 11))
        #expect(try Licensing.Pool.parts(of: most, over: ["html"], in: Self.shared).map(\.amount) == [6_917_529_027_641_081_856, 6_917_529_027_641_081_855])
    }

    @Test func `more than the largest amount to divide, and weights that add up to more, are refused`() {
        let heavy = Licensing.Pool(percent: 100, packages: [.init(name: "html", weight: .max, creators: [])])
        #expect(throws: Cardinal.Error.overflow) { try Licensing.Pool.parts(of: .max, over: ["html"], in: .init(percent: 101, packages: [])) }
        #expect(throws: Cardinal.Error.overflow) { try Licensing.Pool.parts(of: 100, over: ["html", "json"], in: heavy) }
        #expect(throws: Cardinal.Error.overflow) { try Licensing.Pool.statement(for: Self.ada, of: [(.max, ["html"])], in: .init(percent: 101, packages: [])) }
    }

    @Test func `packages without weight take nothing`() throws {
        let weightless = Licensing.Pool(percent: 100, packages: [.init(name: "html", weight: 0, creators: [])])
        #expect(try Licensing.Pool.parts(of: 100, over: ["html"], in: weightless).isEmpty)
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
}
