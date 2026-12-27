import Cardinal
import ISO_8601_1
public import Licensing
public import Time

extension Licensing {
    public struct Sale: Swift.Sendable {
        public let grants: Licensing.Grants
        public let checkout: Licensing.Checkout
        public let prefix: Swift.String
        public let letter: @Sendable (Licensing.Grant) async throws(Licensing.Unavailable) -> Swift.Void

        public init(
            grants: Licensing.Grants,
            checkout: Licensing.Checkout,
            prefix: Swift.String,
            letter: @escaping @Sendable (Licensing.Grant) async throws(Licensing.Unavailable) -> Swift.Void
        ) {
            self.grants = grants
            self.checkout = checkout
            self.prefix = prefix
            self.letter = letter
        }
    }
}

extension Licensing.Sale {
    public static func receive(_ delivery: Licensing.Checkout.Delivery, in sale: Self) async throws(Failure) -> Outcome {
        let event: Licensing.Checkout.Event
        do throws(Licensing.Checkout.Failure) {
            event = try await sale.checkout.read(delivery: delivery)
        } catch {
            switch error {
            case .forged: throw .forged
            case .malformed: throw .malformed
            case .unavailable: throw .unavailable
            }
        }
        do throws(Licensing.Unavailable) {
            switch event {
            case .paid(let paid):
                var grant = try await sale.grants.record(
                    grant: Licensing.Grant(
                        number: Licensing.Grant.number(sale.prefix, for: paid.payment),
                        licensee: paid.licensee,
                        email: paid.email,
                        plan: paid.plan,
                        term: paid.term,
                        amount: paid.amount,
                        currency: paid.currency,
                        since: delivery.moment,
                        payment: paid.payment,
                        subscription: paid.subscription,
                        test: paid.test,
                        holder: paid.holder,
                        customer: paid.customer
                    )
                )
                let outcome: Outcome
                if grant.mailed == nil {
                    try await sale.letter(grant)
                    try await sale.grants.mailed(payment: grant.payment, moment: delivery.moment)
                    grant.mailed = delivery.moment
                    outcome = .granted(grant)
                } else {
                    outcome = .known(grant)
                }
                if paid.term == .once {
                    let fee: Cardinal =
                        if let intent = paid.intent { try await sale.settlement(.intent(intent)).fee } else { .zero }
                    _ = try await sale.grants.received(
                        receipt: Licensing.Receipt(
                            id: paid.payment,
                            payment: paid.payment,
                            subscription: nil,
                            amount: paid.amount,
                            tax: paid.tax,
                            fee: fee,
                            currency: paid.currency,
                            moment: delivery.moment,
                            test: paid.test,
                            intent: paid.intent
                        )
                    )
                }
                return outcome

            case .received(let id, let subscription, let amount, let tax, let currency, let test):
                let settlement = try await sale.settlement(.invoice(id))
                return .received(
                    try await sale.grants.received(
                        receipt: Licensing.Receipt(
                            id: id,
                            payment: nil,
                            subscription: subscription,
                            amount: amount,
                            tax: tax,
                            fee: settlement.fee,
                            currency: currency,
                            moment: delivery.moment,
                            test: test,
                            intent: settlement.intent
                        )
                    )
                )

            case .refunded(let intent, let total, let test):
                return .refunded(try await sale.grants.returned(intent: intent, total: total, moment: delivery.moment, test: test))

            case .ended(let subscription):
                return .ended(try await sale.grants.ended(subscription: subscription, moment: delivery.moment))

            case .other:
                return .ignored
            }
        } catch {
            throw .unavailable
        }
    }

    private func settlement(_ reference: Licensing.Checkout.Settled.Reference) async throws(Licensing.Unavailable) -> Licensing.Checkout.Settled {
        do throws(Licensing.Checkout.Failure) {
            return try await checkout.settlement(reference: reference)
        } catch {
            throw Licensing.Unavailable()
        }
    }

    public static func give(_ grant: Licensing.Grant, at moment: Time.Instant, in sale: Self) async throws(Licensing.Unavailable) -> Licensing.Grant {
        var held = try await sale.grants.record(grant: grant)
        guard held.mailed == nil else { return held }
        try await sale.letter(held)
        try await sale.grants.mailed(payment: held.payment, moment: moment)
        held.mailed = moment
        return held
    }

    public func give(_ grant: Licensing.Grant, at moment: Time.Instant) async throws(Licensing.Unavailable) -> Licensing.Grant {
        try await Self.give(grant, at: moment, in: self)
    }

    public static func statement(
        for creator: Licensing.Creator,
        from: Time.Instant,
        until: Time.Instant,
        by pool: Licensing.Pool,
        mode: Licensing.Mode = .live,
        in sale: Self
    ) async throws(Licensing.Unavailable) -> [Licensing.Receipt.Share] {
        try await income(for: creator, from: from, until: until, by: pool, mode: mode, in: sale).map(\.share)
    }

    static func income(
        for creator: Licensing.Creator,
        from: Time.Instant,
        until: Time.Instant,
        by pool: Licensing.Pool,
        mode: Licensing.Mode,
        in sale: Self
    ) async throws(Licensing.Unavailable) -> [(moment: Time.Instant, share: Licensing.Receipt.Share)] {
        let reach = Swift.Int128(Swift.max(pool.span, 1) &- 1) &* Swift.Int128(Licensing.Pool.year)
        let earliest = Time.Instant(secondsSinceUnixEpoch: Swift.Int64(clamping: Swift.Int128(from.seconds) &- reach))
        let receipts = try await sale.grants.receipts(from: earliest, until: until)
        do throws(Cardinal.Error) {
            var income: [(moment: Time.Instant, share: Licensing.Receipt.Share)] = []
            for counted in receipts where counted.receipt.test == (mode == .test) {
                guard let divided = counted.divided else { continue }
                for entry in try counted.receipt.entries(in: pool) {
                    let moment = Swift.max(entry.moment, divided)
                    guard moment >= from, moment < until else { continue }
                    for part in try Licensing.Pool.parts(of: entry.net, over: counted.dependencies, in: pool) where part.creator == creator {
                        income.append((moment: moment, share: Licensing.Receipt.Share(receipt: counted.receipt.id, currency: counted.receipt.currency, part: part)))
                    }
                }
            }
            return income
        } catch {
            throw Licensing.Unavailable()
        }
    }

    public func receive(_ delivery: Licensing.Checkout.Delivery) async throws(Failure) -> Outcome {
        try await Self.receive(delivery, in: self)
    }
}

extension Licensing.Sale {
    public static func payouts(
        for creator: Licensing.Creator,
        in period: Licensing.Payout.Period,
        by pool: Licensing.Pool,
        mode: Licensing.Mode = .live,
        in sale: Self
    ) async throws(Licensing.Unavailable) -> [Licensing.Payout] {
        let shares = try await statement(for: creator, from: period.from, until: period.until, by: pool, mode: mode, in: sale)
        let refunds = try await refunds(for: creator, from: period.from, until: period.until, by: pool, mode: mode, in: sale)
        do throws(Cardinal.Error) {
            return try Licensing.Payout.payouts(for: creator, in: period, of: shares, minus: refunds, mode: mode)
        } catch {
            throw Licensing.Unavailable()
        }
    }

    public static func refund(_ refund: Licensing.Refund, in sale: Self) async throws(Licensing.Unavailable) -> Swift.Bool {
        try await sale.grants.refunded(refund: refund)
    }

    public static func refunds(
        for creator: Licensing.Creator,
        from: Time.Instant,
        until: Time.Instant,
        by pool: Licensing.Pool,
        mode: Licensing.Mode = .live,
        in sale: Self
    ) async throws(Licensing.Unavailable) -> [Licensing.Receipt.Share] {
        let counted = try await sale.grants.refunds(from: Time.Instant(secondsSinceUnixEpoch: 0), until: until)
            .filter { $0.refund.test == (mode == .test) }
        let taken: [(moment: Time.Instant, share: Licensing.Receipt.Share)]
        do throws(Cardinal.Error) {
            taken = try Self.taken(from: creator, until: until, by: pool, of: counted)
        } catch {
            throw Licensing.Unavailable()
        }
        let current = taken.filter { $0.moment >= from }.map(\.share)
        let earlier = taken.filter { $0.moment < from }
        guard let first = earlier.lazy.map(\.moment).min() else { return current }
        let schedule = try await sale.grants.schedule(creator: creator)
        let start = try beginning(of: first, in: schedule)
        let received = try await income(for: creator, from: start, until: from, by: pool, mode: mode, in: sale)
        var refunded: [Time.Instant: [Licensing.Receipt.Share]] = [:]
        for entry in earlier { refunded[try beginning(of: entry.moment, in: schedule), default: []].append(entry.share) }
        var earned: [Time.Instant: [Licensing.Receipt.Share]] = [:]
        for entry in received { earned[try beginning(of: entry.moment, in: schedule), default: []].append(entry.share) }
        var carried: [Licensing.Receipt.Share] = []
        do throws(Cardinal.Error) {
            for period in Swift.Set(refunded.keys).union(earned.keys).sorted() {
                carried = try Licensing.Receipt.Share.outstanding(carried + (refunded[period] ?? []), after: earned[period] ?? [])
            }
        } catch {
            throw Licensing.Unavailable()
        }
        return carried + current
    }

    private static func taken(
        from creator: Licensing.Creator,
        until: Time.Instant,
        by pool: Licensing.Pool,
        of refunds: [Licensing.Refund.Counted]
    ) throws(Cardinal.Error) -> [(moment: Time.Instant, share: Licensing.Receipt.Share)] {
        var returned: [Swift.String: Cardinal] = [:]
        var taken: [(moment: Time.Instant, share: Licensing.Receipt.Share)] = []
        for counted in refunds {
            guard let divided = counted.divided, let receipt = counted.receipt else { continue }
            let earlier = returned[receipt.id] ?? .zero
            returned[receipt.id] = try earlier.add.exact(counted.refund.net)
            let moment = Swift.max(counted.refund.moment, divided)
            guard moment < until else { continue }
            for part in try receipt.parts(returning: counted.refund.net, after: earlier, over: counted.dependencies, in: pool) where part.creator == creator {
                taken.append((moment: moment, share: Licensing.Receipt.Share(receipt: counted.refund.id, currency: counted.refund.currency, part: part)))
            }
        }
        return taken
    }

    private static func beginning(
        of moment: Time.Instant,
        in schedule: Licensing.Payout.Schedule
    ) throws(Licensing.Unavailable) -> Time.Instant {
        do throws(ISO.`8601`.`1`.CalendarDate.Error) {
            return try schedule.period(of: moment).from
        } catch {
            throw Licensing.Unavailable()
        }
    }

    public static func pay(
        _ creator: Licensing.Creator,
        to account: Swift.String,
        in period: Licensing.Payout.Period,
        by pool: Licensing.Pool,
        mode: Licensing.Mode = .live,
        over payouts: Licensing.Payouts,
        in sale: Self
    ) async throws(Licensing.Payout.Failure) -> [Licensing.Payout.Paid] {
        let owed: [Licensing.Payout]
        do throws(Licensing.Unavailable) {
            guard try await !sale.grants.schedule(creator: creator).rhythm(at: period.from).isInvoiced else { return [] }
            owed = try await Self.payouts(for: creator, in: period, by: pool, mode: mode, in: sale)
        } catch {
            throw .unavailable(0)
        }
        guard !owed.isEmpty else { return [] }
        guard try await payouts.ready(account: account) else { throw .unready }
        var paid: [Licensing.Payout.Paid] = []
        for payout in owed {
            let settled: Swift.Bool
            do throws(Licensing.Unavailable) {
                settled = try await sale.grants.settled(payout: payout) != nil
            } catch {
                throw .unavailable(0)
            }
            guard !settled else { continue }
            let reference = try await payouts.pay(payout: payout, account: account)
            do throws(Licensing.Unavailable) {
                try await sale.grants.settle(payout: payout, reference: reference, moment: Time.Instant(secondsSinceUnixEpoch: period.until.seconds))
            } catch {
                throw .unavailable(0)
            }
            paid.append(Licensing.Payout.Paid(payout: payout, reference: reference))
        }
        return paid
    }
}

extension Licensing.Sale {
    public static func invoiced(
        _ creator: Licensing.Creator,
        in period: Licensing.Payout.Period,
        reference: Swift.String,
        by pool: Licensing.Pool,
        mode: Licensing.Mode = .live,
        at moment: Time.Instant,
        in sale: Self
    ) async throws(Licensing.Payout.Invoice.Failure) -> [Licensing.Payout.Paid] {
        guard period.until <= moment else { throw .unfinished }
        let schedule: Licensing.Payout.Schedule
        do throws(Licensing.Unavailable) {
            schedule = try await sale.grants.schedule(creator: creator)
        } catch {
            throw .unavailable
        }
        let held: Licensing.Payout.Period
        do throws(ISO.`8601`.`1`.CalendarDate.Error) {
            held = try schedule.period(of: period.from)
        } catch {
            throw .unavailable
        }
        guard schedule.rhythm(at: period.from).isInvoiced, period == held else { throw .uninvoiced }
        do throws(Licensing.Unavailable) {
            var paid: [Licensing.Payout.Paid] = []
            for payout in try await payouts(for: creator, in: period, by: pool, mode: mode, in: sale) {
                guard try await sale.grants.settled(payout: payout) == nil else { continue }
                try await sale.grants.settle(payout: payout, reference: reference, moment: moment)
                paid.append(Licensing.Payout.Paid(payout: payout, reference: reference))
            }
            return paid
        } catch {
            throw .unavailable
        }
    }
}
