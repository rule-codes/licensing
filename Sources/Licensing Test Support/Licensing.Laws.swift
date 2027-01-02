public import Licensing
public import Package

#if Shop
    public import Licensing_Shop
#endif

extension Licensing {
    public enum Laws {}
}

extension Licensing.Laws {
    public static func records(
        _ grant: Licensing.Grant,
        in grants: some Licensing.Grants.Interface
    ) async throws(Licensing.Unavailable) -> Bool {
        let first = try await grants.record(grant: grant)
        let second = try await grants.record(grant: grant)
        let found = try await grants.grant(payment: grant.payment)
        return first == second && found == first
    }

    public static func starts(
        _ subscription: Licensing.Subscription,
        in subscriptions: some Licensing.Subscriptions.Interface
    ) async throws(Licensing.Unavailable) -> Bool {
        let first = try await subscriptions.started(subscription: subscription)
        let second = try await subscriptions.started(subscription: subscription)
        let held = try await subscriptions.held(holder: subscription.holder)
        return first == second && held.contains(first)
    }

    public static func keeps(
        _ key: Swift.String,
        in keys: some Licensing.Keys.Interface
    ) async throws(Licensing.Keys.Unavailable) -> Bool {
        try await keys.store(key)
        let kept = try await keys.callAsFunction()
        try await keys.store(nil)
        let dropped = try await keys.callAsFunction()
        return kept == key && dropped == nil
    }

    public static func refuses(
        forged delivery: Licensing.Checkout.Delivery,
        checkout: some Licensing.Checkout.Interface
    ) async -> Bool {
        do throws(Licensing.Checkout.Failure) {
            _ = try await checkout.read(delivery: delivery)
            return false
        } catch {
            return error == .forged
        }
    }

    public static func refuses(
        forged delivery: Licensing.Checkout.Delivery,
        meter: some Licensing.Meter.Interface
    ) async -> Bool {
        do throws(Licensing.Checkout.Failure) {
            _ = try await meter.read(delivery: delivery)
            return false
        } catch {
            return error == .forged
        }
    }

    public static func pays(
        _ payout: Licensing.Payout,
        to account: Swift.String,
        over payouts: some Licensing.Payouts.Interface
    ) async throws(Licensing.Payout.Failure) -> Bool {
        let first = try await payouts.pay(payout: payout, account: account)
        let second = try await payouts.pay(payout: payout, account: account)
        return first == second
    }

    public static func repeats(
        _ report: Licensing.Diagnostics,
        of product: Package.Product.Name,
        over client: some Licensing.Client.Interface
    ) async throws(Licensing.Client.Failure) -> Bool {
        try await client.send(product: product, report: report)
        try await client.send(product: product, report: report)
        return true
    }
}

#if Shop
    extension Licensing.Laws {
        public static func refuses(
            forged delivery: Licensing.Checkout.Delivery,
            purchases: some Licensing.Shop.Purchases.Interface
        ) async -> Bool {
            do throws(Licensing.Checkout.Failure) {
                _ = try await purchases.read(delivery: delivery)
                return false
            } catch {
                return error == .forged
            }
        }
    }
#endif
