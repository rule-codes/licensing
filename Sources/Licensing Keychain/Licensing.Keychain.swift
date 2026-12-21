#if canImport(Security)

    import File_System
    import Path
    public import Keychain_Security
    public import Licensing
    public import Time

    extension Licensing {
        public struct Keychain: Sendable {
            public let product: Swift.String

            public init(product: Swift.String) {
                self.product = product
            }
        }
    }

    extension Licensing.Keychain {
        static func item(_ keychain: Self, _ account: Swift.String) -> Keychain_Security::Keychain.Item {
            .init(service: "com.coenttb.licensing.\(keychain.product)", account: account)
        }

        static func key(_ keychain: Self) throws(Keychain_Security::Keychain.Error) -> Swift.String? {
            try Self.item(keychain, "license").read()
        }

        static func store(_ keychain: Self, _ key: Swift.String?) throws(Keychain_Security::Keychain.Error) {
            if let key { try Self.item(keychain, "license").write(key) } else { try Self.item(keychain, "license").remove() }
        }

        static func file(_ keychain: Self) -> File? {
            do throws(Path.Error) {
                let support = try File.Path.Application.support
                return File(try Path(validating: "\(support.string)/com.coenttb.licensing/\(keychain.product).trial"))
            } catch {
                return nil
            }
        }

        static func read(_ file: File?) -> Swift.String? {
            guard let file else { return nil }
            do throws(File.System.Read.Full.Error) {
                return try file.read.existing().map { Swift.String(decoding: $0.map(\.underlying), as: UTF8.self) }
            } catch {
                return nil
            }
        }

        static func write(_ text: Swift.String, to file: File?) -> Bool {
            guard let file, let parent = file.parent else { return false }
            do throws(File.System.Create.Directory.Error) {
                try File.Directory(parent.path).create.recursive()
            } catch {
                return false
            }
            do throws(File.System.Write.Atomic.Error) {
                try file.write.atomic(text)
                return true
            } catch {
                return false
            }
        }

        static func recorded(_ keychain: Self) -> Swift.String? {
            do throws(Keychain_Security::Keychain.Error) {
                return try Self.item(keychain, "trial-start").read()
            } catch {
                return nil
            }
        }

        static func record(_ keychain: Self, _ text: Swift.String) -> Bool {
            do throws(Keychain_Security::Keychain.Error) {
                try Self.item(keychain, "trial-start").write(text)
                return true
            } catch {
                return false
            }
        }

        static func trial(_ keychain: Self, _ now: Time.Instant, installed: Time.Instant?) -> Time.Instant {
            let file = Self.file(keychain)
            let records = [Self.recorded(keychain), Self.read(file)]
            let trial = Licensing.Trial.reconcile(records, now: now)
            let kept = Self.record(keychain, trial.text)
            let written = Self.write(trial.text, to: file)
            if kept || written || records.contains(where: { $0 != nil }) { return trial.start(at: now) }
            return min(installed ?? now, now)
        }

        static func used(_ keychain: Self, _ now: Time.Instant, on day: Int64?) -> Int {
            let file = Self.file(keychain)
            var trial = Licensing.Trial.reconcile([Self.recorded(keychain), Self.read(file)], now: now)
            if let day { trial = trial.using(day) }
            _ = Self.record(keychain, trial.text)
            _ = Self.write(trial.text, to: file)
            return trial.used
        }

        public func key() throws(Keychain_Security::Keychain.Error) -> Swift.String? { try Self.key(self) }

        public func store(_ key: Swift.String?) throws(Keychain_Security::Keychain.Error) { try Self.store(self, key) }

        public func trial(_ now: Time.Instant, installed: Time.Instant? = nil) -> Time.Instant {
            Self.trial(self, now, installed: installed)
        }

        /// The days of use counted so far, with `day` counted first when it is given.
        public func used(_ now: Time.Instant, on day: Int64? = nil) -> Int {
            Self.used(self, now, on: day)
        }
    }

#endif
