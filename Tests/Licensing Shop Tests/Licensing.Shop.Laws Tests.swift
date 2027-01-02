#if Shop
    import Licensing
    import Licensing_Test_Support
    import Testing

    import Licensing_Shop

    @Suite struct `Licensing.Shop.Laws Tests` {
        @Test func `the purchases refuse a delivery with another signature`() async {
            let delivery = Licensing.Checkout.Delivery(body: Array("returned cs_test_1".utf8), signature: "other", moment: Counter.opened)
            #expect(await Licensing.Laws.refuses(forged: delivery, purchases: Counter().account(.test).purchases))
        }
    }
#endif
