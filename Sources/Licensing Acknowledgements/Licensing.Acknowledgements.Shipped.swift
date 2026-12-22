extension Licensing.Acknowledgements {
    public struct Shipped: Sendable, Equatable {
        public let packages: Swift.Set<Package.Dependency.Evaluation.Identity>

        public let missing: [Package.Product.Name]

        public init(packages: Swift.Set<Package.Dependency.Evaluation.Identity>, missing: [Package.Product.Name]) {
            self.packages = packages
            self.missing = missing
        }
    }
}

extension Licensing.Acknowledgements.Shipped {
    public init(
        products: [Package.Product.Name],
        root: Package.Manifest.Evaluation,
        manifest: @escaping (Package.Dependency.Evaluation.Identity) -> Package.Manifest.Evaluation?
    ) {
        var walk = Walk(manifest: manifest)
        let available = Swift.Set(root.products.map(\.name))
        for name in products where available.contains(name) {
            walk.product(name, in: nil, root)
        }
        self.init(packages: walk.shipped, missing: products.filter { !available.contains($0) })
    }
}

extension Licensing.Acknowledgements.Shipped: Swift.Hashable {}
