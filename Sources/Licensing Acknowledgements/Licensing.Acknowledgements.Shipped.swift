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
        for name in products where root.products.contains(where: { $0.name == name }) {
            walk.product(name, in: nil, root)
        }
        self.init(packages: walk.shipped, missing: products.filter { name in !root.products.contains { $0.name == name } })
    }
}
