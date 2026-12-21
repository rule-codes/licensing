#if canImport(Security)

    import Foundation
    public import Licensing
    public import Licensing_Keychain
    public import Time
    import Time_Foundation_Integration

    extension Licensing.Keychain {
        public static func installed() -> Time.Instant? {
            let values: URLResourceValues
            do {
                values = try Bundle.main.bundleURL.resourceValues(forKeys: [.creationDateKey])
            } catch {
                return nil
            }
            guard let created = values.creationDate else { return nil }
            do throws(Time.Instant.Error) {
                return try Time.Instant(created)
            } catch {
                return nil
            }
        }
    }

#endif
