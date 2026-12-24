#if Shop
    import Licensing

    extension Licensing.Shop.Letter {
        struct Owed {
            let license: Licensing.License
            let mode: Licensing.Mode
            let thanks: String?
        }
    }
#endif
