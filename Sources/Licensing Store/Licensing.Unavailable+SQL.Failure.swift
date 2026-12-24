public import ISO_9075_3
public import Licensing
public import SQL

extension Licensing.Unavailable: SQL.Failure {
    public init(_ error: ISO.`9075`.`3`.Error) {
        self.init()
    }
}
