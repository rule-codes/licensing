public import Interface

extension Licensing {
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable"])
    public struct Payouts: Payouts.Interface, Sendable {
        public protocol Interface {
            func open(payee: Licensing.Payee, email: Licensing.Email) async throws(Licensing.Payout.Failure) -> Swift.String
            func onboard(account: Swift.String, back: Swift.String, again: Swift.String) async throws(Licensing.Payout.Failure) -> Swift.String
            func ready(account: Swift.String) async throws(Licensing.Payout.Failure) -> Swift.Bool
            func pay(payout: Licensing.Payout, account: Swift.String) async throws(Licensing.Payout.Failure) -> Swift.String
        }
    }
}
