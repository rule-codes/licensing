public import ISO_9075_Call_Level_Interface
public import Licensing
public import SQL

extension Licensing.Unavailable: SQL.Failure {
    public init(_ error: ISO.`9075`.Error) {
        self.init()
    }
}
