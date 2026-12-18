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

    public var page: Swift.String {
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
        return """
            ---
            title: "\(name): acknowledgements"
            ---

            # \(name): acknowledgements

            <pre class="acknowledgements">
            \(escaped)</pre>

            """
    }
}
