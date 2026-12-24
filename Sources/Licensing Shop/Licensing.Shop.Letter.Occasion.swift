#if Shop
    public import Licensing

    extension Licensing.Shop.Letter {
        public enum Occasion: Hashable, Sendable {
            case purchase
            case resend
            case gift
            case reissue
        }
    }

    extension Licensing.Shop.Letter.Occasion {
        func opening(_ licenses: Int) -> String {
            switch self {
            case .purchase: "Thank you for your purchase."
            case .resend: licenses == 1 ? "Here is your license again." : "Here are your licenses again."
            case .gift: "Here is your license."

            case .reissue:
                licenses == 1
                    ? "Your license has a new key. Paste it in the app's License window: the old key stops working in a coming update."
                    : "Your licenses have new keys. Paste them in the app's License window: the old keys stop working in a coming update."
            }
        }

        var question: String {
            self == .gift ? "Questions?" : "Questions, or a refund within 14 days?"
        }
    }
#endif
