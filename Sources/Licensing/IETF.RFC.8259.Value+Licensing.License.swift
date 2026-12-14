public import IETF_RFC_8259
import ISO_8601

extension Licensing.License {
    public init?(_ value: IETF.RFC.`8259`.Value) {
        guard let product = value["product"]?.string, let email = value["email"]?.string,
            let edition = value["edition"]?.string, let purchase = value["purchase"]?.string,
            let issued = value["issued"]?.string.flatMap(ISO.`8601`.CalendarDate.init(extended:)),
            let updatesUntil = value["updatesUntil"]?.string.flatMap(ISO.`8601`.CalendarDate.init(extended:))
        else { return nil }
        self.init(product: product, email: Licensing.Email(email), edition: edition, purchase: purchase, issued: issued, updatesUntil: updatesUntil)
    }
}
