public import Interface
public import Package

extension Licensing {
    @Interface(inputConformances: ["Swift.Equatable", "Swift.Sendable"])
    public struct Client: Client.Interface, Sendable {
        public protocol Interface {
            func send(product: Package.Product.Name, report: Licensing.Diagnostics) async throws(Licensing.Client.Failure)
            func resend(product: Package.Product.Name, request: Licensing.Resend) async throws(Licensing.Client.Failure)
        }
    }
}
