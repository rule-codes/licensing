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
}
