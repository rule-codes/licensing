extension Licensing.Checkout {
    public static let closed = Self(
        open: { _ throws(Licensing.Checkout.Failure) in throw .unavailable(503) },
        manage: { _ throws(Licensing.Checkout.Failure) in throw .unavailable(503) },
        read: { _ throws(Licensing.Checkout.Failure) in throw .unavailable(503) },
        settlement: { _ throws(Licensing.Checkout.Failure) in throw .unavailable(503) }
    )
}
