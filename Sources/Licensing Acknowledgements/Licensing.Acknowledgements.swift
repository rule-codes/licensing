import Byte
public import ECMA_424
import ECMA_427
import IETF_RFC_8259

extension Licensing {
    public struct Acknowledgements: Sendable, Equatable {
        public let name: Swift.String

        public let entries: [Entry]

        public init(name: Swift.String, entries: [Entry]) {
            self.name = name
            self.entries = entries.sorted { $0.identity.underlying < $1.identity.underlying }
        }
    }
}

extension Licensing.Acknowledgements {
    public var failures: [Swift.String] {
        entries.compactMap { entry in
            switch entry.license {
            case .missing: "\(entry.identity.underlying) has no license file"
            case .unrecognized: "\(entry.identity.underlying)'s license is not recognized"
            default: nil
            }
        }
    }

    public var text: Swift.String {
        var groups: [(entries: [Entry], licenses: [Swift.String])] = []
        var index: [Swift.String: Int] = [:]
        for entry in entries {
            guard !entry.licenses.isEmpty else {
                groups.append(([entry], []))
                continue
            }
            let key = entry.licenses.joined(separator: "\u{0}").split(whereSeparator: \.isWhitespace).joined(separator: " ")
            if let existing = index[key] {
                groups[existing].entries.append(entry)
            } else {
                index[key] = groups.count
                groups.append(([entry], entry.licenses))
            }
        }
        var text = "\(name) includes the following open-source software.\n\n"
        for group in groups {
            for entry in group.entries { text += "== \(entry.identity.underlying) — \(entry.license.name)\n" }
            text += "\n"
            for body in group.licenses { text += body + "\n\n" }
        }
        let noticed = entries.filter { !$0.notices.isEmpty }
        if !noticed.isEmpty {
            text += "NOTICE files\n\n"
            for entry in noticed {
                text += "== \(entry.identity.underlying)\n\n"
                for body in entry.notices { text += body + "\n\n" }
            }
        }
        return Swift.String(text.dropLast())
    }

    public var html: Swift.String {
        var escaped = ""
        escaped.reserveCapacity(text.utf8.count)
        for character in text {
            switch character {
            case "&": escaped += "&amp;"
            case "<": escaped += "&lt;"
            case ">": escaped += "&gt;"
            default: escaped.append(character)
            }
        }
        return escaped
    }

    public var page: Swift.String {
        """
        ---
        title: "\(name): acknowledgements"
        ---

        # \(name): acknowledgements

        <pre class="acknowledgements">
        \(html)</pre>

        """
    }
}

extension Licensing.Acknowledgements {
    public func bom() throws(ECMA.`424`.Error) -> ECMA.`424`.BOM {
        var components: [ECMA.`424`.Component] = []
        components.reserveCapacity(entries.count)
        for entry in entries {
            components.append(
                try ECMA.`424`.Component(
                    kind: .library,
                    reference: ECMA.`424`.Reference(entry.identity.underlying),
                    name: entry.identity.underlying,
                    version: entry.purl?.version,
                    licenses: entry.license.identifier.map { [.license(ECMA.`424`.License($0))] } ?? [],
                    purl: entry.purl
                )
            )
        }
        return try ECMA.`424`.BOM(
            metadata: ECMA.`424`.Metadata(component: try ECMA.`424`.Component(kind: .application, name: name)),
            components: components
        )
    }

    public func sbom() throws(ECMA.`424`.Error) -> Swift.String {
        let bytes: [Byte] = IETF.RFC.`8259`.Encode.encode(try bom().json, options: .init(prettyPrint: true))
        return Swift.String(decoding: bytes, as: UTF8.self) + "\n"
    }
}

extension Licensing.Acknowledgements: Swift.Hashable {}
