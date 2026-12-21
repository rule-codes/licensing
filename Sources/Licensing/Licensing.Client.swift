public import Interface

extension Licensing {
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable"])
    public struct Client: Client.Interface, Sendable {
        public protocol Interface {
            func send(product: Swift.String, report: Licensing.Diagnostics.Report) async throws(Licensing.Client.Failure)
            func resend(product: Swift.String, request: Licensing.Resend) async throws(Licensing.Client.Failure)
        }
    }
}

extension Licensing.Client {
    public enum Failure: Swift.Error, Swift.Sendable, Swift.Equatable {
        case refused(Swift.Int)
        case unreachable
        case unreadable
    }
}
