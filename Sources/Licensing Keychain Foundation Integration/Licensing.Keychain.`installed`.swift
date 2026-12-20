#if canImport(Security)

    import Foundation
    public import Licensing
    public import Licensing_Keychain
    public import Time
    import Time_Foundation_Integration

    extension Licensing.Keychain {
        public static func installed() -> Time.Instant? {
            // swift-linter:disable:next try optional
            // REASON: URL.resourceValues(forKeys:) throws untyped (Foundation), so no typed catch can name its error.
            guard let created = (try? Bundle.main.bundleURL.resourceValues(forKeys: [.creationDateKey]))?.creationDate else { return nil }
            do throws(Time.Instant.Error) {
                return try Time.Instant(created)
            } catch {
                return nil
            }
        }
    }

#endif
