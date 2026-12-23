#if canImport(Security)

    import Keychain_Security
    public import Licensing
    public import Package

    extension Licensing.Keys {
        public static func keychain(
            product: Package.Product.Name,
            _ compiled: Licensing.Configuration.Build,
            activated: @escaping @Sendable () async -> Void = {}
        ) -> Self {
            let keychain = Licensing.Keychain(product: Package.Product.Name(String(Licensing.Scheme(product, compiled))))
            return Self(
                { _ throws(Licensing.Keys.Unavailable) in
                    do throws(Keychain_Security::Keychain.Error) {
                        return try keychain.key()
                    } catch {
                        throw .unreadable
                    }
                },
                store: { request throws(Licensing.Keys.Unavailable) in
                    do throws(Keychain_Security::Keychain.Error) {
                        try keychain.store(request.key)
                    } catch {
                        throw .unwritable
                    }
                },
                trial: { request in keychain.trial(request.now) },
                activated: { _ in await activated() }
            )
        }
    }

#endif
