public import Coder
public import JSON

extension Licensing.Email: JSON.Coded {
    public static var coder: Map<Swift.String, Licensing.Email, JSON.Error>.Coder<JSON.String> {
        Map.Coder(
            upstream: JSON.String(),
            forward: { (text: consuming Swift.String) throws(JSON.Error) in Licensing.Email(text) },
            backward: { (email: borrowing Licensing.Email) throws(JSON.Error) in email.written }
        )
    }
}
