extension Licensing.Acknowledgements.Shipped {
    struct Walk {
        let manifest: (Package.Dependency.Evaluation.Identity) -> Package.Manifest.Evaluation?

        var shipped: Swift.Set<Package.Dependency.Evaluation.Identity> = []

        var visited: Swift.Set<Swift.String> = []

        var loaded: [Package.Dependency.Evaluation.Identity: Package.Manifest.Evaluation?] = [:]

        init(manifest: @escaping (Package.Dependency.Evaluation.Identity) -> Package.Manifest.Evaluation?) {
            self.manifest = manifest
        }
    }
}

extension Licensing.Acknowledgements.Shipped.Walk {
    mutating func load(_ identity: Package.Dependency.Evaluation.Identity) -> Package.Manifest.Evaluation? {
        if let known = loaded[identity] { return known }
        let found = manifest(identity)
        loaded[identity] = found
        return found
    }

    mutating func product(_ name: Package.Product.Name, in package: Package.Dependency.Evaluation.Identity?, _ evaluation: Package.Manifest.Evaluation) {
        for product in evaluation.products where product.name == name {
            for target in product.targets {
                walk(target, in: package, evaluation)
            }
        }
    }

    mutating func walk(_ name: Package.Target.Name, in package: Package.Dependency.Evaluation.Identity?, _ evaluation: Package.Manifest.Evaluation) {
        guard visited.insert("\(package?.underlying ?? "")\u{0}\(name.underlying)").inserted,
            let target = evaluation.targets.first(where: { $0.name == name }),
            Self.linked(target.kind)
        else { return }
        if let package { shipped.insert(package) }
        let local = Swift.Set(evaluation.targets.map(\.name.underlying))
        for dependency in target.dependencies {
            switch dependency {
            case .target(let name):
                walk(name, in: package, evaluation)

            case .product(let name, let other):
                guard let identity = Self.identity(of: other.underlying, in: evaluation), let found = load(identity) else { continue }
                product(name, in: identity, found)

            case .byName(let name):
                if local.contains(name) {
                    walk(.init(_unchecked: name), in: package, evaluation)
                } else {
                    for identity in evaluation.dependencies.map(\.identity) {
                        guard let found = load(identity), found.products.contains(where: { $0.name.underlying == name }) else { continue }
                        product(.init(_unchecked: name), in: identity, found)
                        break
                    }
                }
            }
        }
    }

    static func linked(_ kind: Package.Manifest.Target.Kind) -> Swift.Bool {
        switch kind {
        case .regular, .executable, .binary, .system: true
        case .test, .plugin, .macro: false
        }
    }

    static func identity(of package: Swift.String, in evaluation: Package.Manifest.Evaluation) -> Package.Dependency.Evaluation.Identity? {
        let name = package.lowercased()
        return evaluation.dependencies.lazy.map(\.identity).first { $0.underlying.lowercased() == name }
    }
}
