public import ISO_4217
public import ISO_9075_2
public import Licensing
public import SQL

extension Licensing {
    public struct Currency: SQL.Query.Representable, Swift.Hashable, Swift.Sendable {
        public var output: ISO.`4217`.Code

        public init(output: ISO.`4217`.Code) {
            self.output = output
        }
    }
}

extension Licensing.Currency: SQL.Query.Bindable {
    public var parameter: ISO.`9075`.`2`.Value { output.value.lowercased().parameter }
}

extension Licensing.Currency: SQL.Query.Decodable {
    public init(decoder: inout some SQL.Query.Decoder & ~Escapable) throws(SQL.Query.Decoding.Error) {
        let text = try Swift.String(decoder: &decoder)
        do throws(ISO.`4217`.Code.Error) {
            self.init(output: try ISO.`4217`.Code(text))
        } catch {
            throw .dataCorrupted("\(text) as \(ISO.`4217`.Code.self)")
        }
    }
}
