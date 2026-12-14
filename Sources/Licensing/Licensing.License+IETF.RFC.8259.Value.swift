public import IETF_RFC_8259
import ISO_8601

extension IETF.RFC.`8259`.Value {
    public init(_ license: Licensing.License) {
        self = [
            "product": .string(license.product),
            "email": .string(license.email.written),
            "edition": .string(license.edition),
            "purchase": .string(license.purchase),
            "issued": .string(license.issued.extended),
            "updatesUntil": .string(license.updatesUntil.extended),
        ]
    }
}
