#if Shop
    import IETF_RFC_8032

    func signer(_ byte: UInt8) -> IETF.RFC.`8032`.Ed25519.PrivateKey {
        do throws(IETF.RFC.`8032`.Ed25519.Error) {
            return try IETF.RFC.`8032`.Ed25519.PrivateKey(rawRepresentation: [UInt8](repeating: byte, count: 32))
        } catch {
            preconditionFailure("a seed of 32 bytes is a key")
        }
    }
#endif
