import XCTest
@testable import Solta5Core

final class SpecPropsTests: XCTestCase {
    private func hx(_ s: String) -> [UInt8] { Bytes.fromHex(s)! }

    func testBuildGetFrame() {
        let frame = Spec.buildFrame([Spec.Request(siid: 1, piid: 2, typeCode: 0)], tid: 1, op: 2)
        XCTAssertEqual(Bytes.hex(frame), "0b20010002010102000000")
    }

    func testParseGetResponse() {
        // siid=1 piid=2 status=0 tcode=3(UINT16) value=0x005b (=91)
        let pt = hx("0f2001000201010200000002305b00")
        let (objects, op) = Spec.parsePayload(pt)
        XCTAssertEqual(op, 2)
        XCTAssertEqual(objects.count, 1)
        let o = objects[0]
        XCTAssertEqual(o.siid, 1)
        XCTAssertEqual(o.piid, 2)
        XCTAssertEqual(o.status, 0)
        XCTAssertEqual(o.tcode, 3)
        XCTAssertEqual(o.value.map { Bytes.hex($0) }, "5b00")
        XCTAssertEqual(Spec.decodeValue(tcode: o.tcode, o.value), .int(91))
    }

    func testSetAckParserVsGetParser() {
        // SET ack: object is exactly 5 bytes (no tl/value), even at status 0.
        let pt = hx("0b20010000010202000000")
        let set = Spec.parseSetResponse(pt)
        XCTAssertEqual(set.objects.count, 1)
        XCTAssertEqual(set.objects[0].status, 0)
        // The GET parser would wrongly try to read tl/value and lose the object.
        let get = Spec.parsePayload(pt)
        XCTAssertEqual(get.objects.count, 0)
    }

    func testDecodeFloat() {
        XCTAssertEqual(Spec.decodeValue(tcode: 9, hx("0000c03f")), .double(1.5))
    }

    func testDecodeSignedInt8() {
        XCTAssertEqual(Spec.decodeValue(tcode: 2, [0xff]), .int(-1))
        XCTAssertEqual(Spec.decodeValue(tcode: 2, [0x80]), .int(-128))
    }

    func testFormatBattery() {
        let f = Catalog.format(siid: 1, piid: 2, tcode: 3, value: hx("5b00"))
        XCTAssertEqual(f.label, "Battery")
        XCTAssertEqual(f.num, 91)
        XCTAssertEqual(f.text, "91 %")
    }

    func testFormatSpeed() {
        // 0x012c = 300 raw -> 3.00 km/h
        let f = Catalog.format(siid: 2, piid: 1, tcode: 3, value: hx("2c01"))
        XCTAssertEqual(f.num, 3.0)
        XCTAssertEqual(f.text, "3 km/h")
    }

    func testFormatSensitiveMasked() {
        let f = Catalog.format(siid: 4, piid: 4, tcode: 10, value: Array("ABC123".utf8))
        XCTAssertTrue(f.secret)
        XCTAssertTrue(f.text.hasPrefix("hidden"))
    }

    func testSessionNonceDerivation() {
        // encApp counter framing: first two bytes are the LE counter.
        let sk = (0..<64).map { UInt8($0) }
        let out = Spec.encApp(sk: sk, counter: 0x0102, frame: [0xaa])
        XCTAssertEqual(out[0], 0x02)
        XCTAssertEqual(out[1], 0x01)
    }
}
