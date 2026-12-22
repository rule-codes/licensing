import ECMA_424

extension Licensing.Acknowledgements {
    public enum License: Sendable, Equatable {
        case apache2

        case mit

        case bsd

        case unrecognized

        case missing

        case pending(Swift.String)
    }
}

extension Licensing.Acknowledgements.License {
    public init(text: Swift.String) {
        self =
            if text.contains("Apache License"), text.contains("Version 2.0") {
                .apache2
            } else if text.contains("Permission is hereby granted, free of charge") {
                .mit
            } else if text.contains("Redistribution and use in source and binary forms") {
                .bsd
            } else {
                .unrecognized
            }
    }

    public var name: Swift.String {
        switch self {
        case .apache2: "Apache License 2.0"
        case .mit: "MIT License"
        case .bsd: "BSD License"
        case .unrecognized: "license not recognized"
        case .missing: "license unknown"
        case .pending: "license not yet published"
        }
    }
}

extension Licensing.Acknowledgements.License {
    var identifier: ECMA.`424`.License.Identifier? {
        switch self {
        case .apache2: .spdx("Apache-2.0")
        case .mit: .spdx("MIT")
        case .bsd, .unrecognized: .name(name)
        case .missing, .pending: nil
        }
    }
}

extension Licensing.Acknowledgements.License: Swift.Hashable {}
