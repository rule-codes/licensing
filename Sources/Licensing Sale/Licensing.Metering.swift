public import Licensing
public import Time

extension Licensing {
    public struct Metering: Swift.Sendable {
        public let subscriptions: Licensing.Subscriptions
        public let meter: Licensing.Meter
        public let price: Swift.String
        public let event: Swift.String
        public let started: @Sendable (Licensing.Subscription) async throws(Licensing.Unavailable) -> Swift.Void
        public let ended: @Sendable (Licensing.Subscription) async throws(Licensing.Unavailable) -> Swift.Void

        public init(
            subscriptions: Licensing.Subscriptions,
            meter: Licensing.Meter,
            price: Swift.String,
            event: Swift.String,
            started: @escaping @Sendable (Licensing.Subscription) async throws(Licensing.Unavailable) -> Swift.Void,
            ended: @escaping @Sendable (Licensing.Subscription) async throws(Licensing.Unavailable) -> Swift.Void
        ) {
            self.subscriptions = subscriptions
            self.meter = meter
            self.price = price
            self.event = event
            self.started = started
            self.ended = ended
        }
    }
}

extension Licensing.Metering {
    public func open(holder: Swift.String, paid: Swift.String, left: Swift.String) async throws(Failure) -> Swift.String {
        guard try await running(holder: holder) == nil else { throw .subscribed }
        do throws(Licensing.Checkout.Failure) {
            return try await meter.open(offer: .init(holder: holder, price: price, paid: paid, left: left))
        } catch {
            throw Failure(error)
        }
    }

    public func receive(_ delivery: Licensing.Checkout.Delivery) async throws(Failure) -> Outcome {
        let event: Licensing.Meter.Event
        do throws(Licensing.Checkout.Failure) {
            event = try await meter.read(delivery: delivery)
        } catch {
            throw Failure(error)
        }
        let moment = Time.Instant(secondsSinceUnixEpoch: Swift.Int64(delivery.moment))
        do throws(Licensing.Unavailable) {
            switch event {
            case .started(let subscription):
                var kept = try await subscriptions.started(subscription: subscription)
                guard kept.until == nil, kept.opened == nil else { return .known(kept) }
                try await started(kept)
                try await subscriptions.opened(id: kept.id, moment: moment)
                kept.opened = moment
                return .started(kept)

            case .ended(let subscription):
                var kept = try await subscriptions.ended(subscription: subscription)
                guard kept.closed == nil else { return .known(kept) }
                try await ended(kept)
                try await subscriptions.closed(id: kept.id, moment: moment)
                kept.closed = moment
                return .ended(kept)

            case .other:
                return .ignored
            }
        } catch {
            throw .unavailable
        }
    }

    public func running(holder: Swift.String) async throws(Failure) -> Licensing.Subscription? {
        do throws(Licensing.Unavailable) {
            return try await subscriptions.held(holder: holder).first { $0.until == nil }
        } catch {
            throw .unavailable
        }
    }

    public func report(_ usage: Licensing.Usage, at moment: Time.Instant) async throws(Failure) -> Swift.Bool {
        guard let subscription = try await running(holder: usage.holder) else { throw .unsubscribed }
        let kept: Licensing.Usage.Report
        do throws(Licensing.Unavailable) {
            kept = try await subscriptions.kept(report: .init(usage: usage, subscription: subscription.id, customer: subscription.customer))
        } catch {
            throw .unavailable
        }
        guard kept.sent == nil else { return false }
        if kept.usage.units > 0 {
            do throws(Licensing.Checkout.Failure) {
                try await meter.report(
                    reading: .init(event: event, customer: kept.customer, units: kept.usage.units, identifier: kept.identifier, moment: moment)
                )
            } catch {
                throw Failure(error)
            }
        }
        do throws(Licensing.Unavailable) {
            try await subscriptions.sent(holder: usage.holder, day: usage.day, moment: moment)
        } catch {
            throw .unavailable
        }
        return true
    }

    public func manage(holder: Swift.String, back: Swift.String) async throws(Failure) -> Swift.String {
        let newest: Licensing.Subscription?
        do throws(Licensing.Unavailable) {
            newest = try await subscriptions.held(holder: holder).first
        } catch {
            throw .unavailable
        }
        guard let newest else { throw .unsubscribed }
        do throws(Licensing.Checkout.Failure) {
            return try await meter.manage(customer: newest.customer, back: back)
        } catch {
            throw Failure(error)
        }
    }
}
