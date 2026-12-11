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

    func testBatteryAcceptsZeroAndRejectsNonPercentageValues() {
        XCTAssertEqual(Catalog.format(siid: 1, piid: 2, tcode: 1, value: [0]).num, 0)
        XCTAssertEqual(Catalog.format(siid: 1, piid: 2, tcode: 1, value: [100]).num, 100)
        XCTAssertNil(Catalog.format(siid: 1, piid: 2, tcode: 1, value: [255]).num)
        XCTAssertNil(Catalog.format(siid: 1, piid: 2, tcode: 0, value: [1]).num)
        XCTAssertNil(Catalog.format(siid: 1, piid: 2, tcode: 3, value: [90]).num)
        XCTAssertNil(Catalog.format(siid: 1, piid: 2, tcode: 3, value: Bytes.u16le(9700)).num)
    }

    func testRemainingCapacityUsesPublishedMilliampHoursForReadsAndReports() throws {
        let read = Spec.parsePayload(hx("0f200100020101030000000230e425")).objects
        let report = Spec.parsePush(hx("0d203700040101030002301414"))

        for (objects, expected) in [(read, 9_700.0), (report, 5_140.0)] {
            let object = try XCTUnwrap(objects.first)
            XCTAssertEqual(object.siid, 1)
            XCTAssertEqual(object.piid, 3)
            let reading = Catalog.format(siid: 1, piid: 3, tcode: object.tcode,
                                         value: try XCTUnwrap(object.value), unitMult: 0.6213712)
            XCTAssertEqual(reading.num, expected)
            XCTAssertTrue(reading.text.hasSuffix(" mAh"))
            let archived = try XCTUnwrap(RideTelemetrySample(property: object))
            XCTAssertEqual(archived.normalizedNumber, expected)
            XCTAssertEqual(archived.unit, "mAh")
        }
    }

    func testRemainingCapacityAcceptsZeroAndRejectsInvalidEncoding() {
        XCTAssertEqual(Catalog.format(siid: 1, piid: 3, tcode: 3, value: [0, 0]).num, 0)
        let malformed: [(Int, [UInt8])] = [(3, [0]), (3, [0, 0, 0]), (1, [10]), (4, [10, 0]), (3, [0xff, 0xff])]
        for (type, bytes) in malformed {
            XCTAssertNil(Catalog.format(siid: 1, piid: 3, tcode: type, value: bytes).num)
            let object = Spec.ParsedObject(siid: 1, piid: 3, status: 0, tcode: type, value: bytes)
            XCTAssertNil(RideTelemetrySample(property: object))
        }
    }

    func testElectricalFieldsUseHundredthsAndPreserveCurrentDirection() throws {
        func reading(_ piid: Int, _ wireValue: Float) throws -> Double {
            let bytes = Bytes.u32le(wireValue.bitPattern)
            return try XCTUnwrap(Catalog.format(siid: 1, piid: piid, tcode: 9, value: bytes).num)
        }
        XCTAssertEqual(try reading(4, 5344), 53.44, accuracy: 0.00001)
        XCTAssertEqual(try reading(5, -125), -1.25, accuracy: 0.00001)
        XCTAssertEqual(try reading(6, 6680), 66.80, accuracy: 0.00001)
        XCTAssertEqual(try reading(5, 1), 0.01, accuracy: 0.00001)
        XCTAssertEqual(try reading(6, 53), 0.53, accuracy: 0.00001)
    }

    func testUnsolicitedReportHasNoStatusAndRejectsTruncatedValues() {
        let push = hx("1520 3700 04 02 010200 0110 5a 010500 0490 0000fac2".replacingOccurrences(of: " ", with: ""))
        let properties = Spec.parsePush(push)
        XCTAssertEqual(properties.map(\.piid), [2, 5])
        XCTAssertEqual(properties.first?.value, [90])
        XCTAssertEqual(Spec.decodeValue(tcode: properties.last?.tcode, properties.last?.value), .double(-125))
        XCTAssertTrue(Spec.parsePush(Array(push.dropLast())).isEmpty)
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

    func testFormatSecretHasNoRaw() {
        let f = Catalog.format(siid: 3, piid: 6, tcode: 10, value: Array("OOBCODE".utf8))
        XCTAssertNil(f.raw)
        let g = Catalog.format(siid: 4, piid: 5, tcode: 10, value: Array("2.7.0_0015.0007".utf8))
        XCTAssertEqual(g.raw, "2.7.0_0015.0007")
    }

    func testEncodeSetValue() {
        XCTAssertEqual(Catalog.encode(1, tcode: 0), [1])
        XCTAssertEqual(Catalog.encode(0, tcode: 0), [0])
        XCTAssertEqual(Catalog.encode(30, tcode: 1), [30])
        XCTAssertEqual(Catalog.encode(11, tcode: 1), [0x0b])
        XCTAssertEqual(Catalog.encode(0x1234, tcode: 3), [0x34, 0x12])
        XCTAssertEqual(Catalog.encode(-1, tcode: 4), [0xff, 0xff])
        XCTAssertEqual(Catalog.encode(2, tcode: 5), [2, 0, 0, 0])
        XCTAssertNil(Catalog.encode(1, tcode: 9))
        XCTAssertNil(Catalog.encode(1, tcode: 10))
    }

    func testRidingModes() {
        XCTAssertEqual(RidingMode.allCases.map { $0.rawValue }, [11, 2, 3, 4])
        XCTAssertEqual(Catalog.writable["1.1"]?.values, [11, 2, 3, 4])
        XCTAssertEqual(RidingMode.letter(raw: 11), "P")
        XCTAssertEqual(RidingMode.letter(raw: 3), "S")
        XCTAssertEqual(RidingMode.letter(raw: 4), "X")
        XCTAssertNil(RidingMode.letter(raw: 7))
        XCTAssertTrue(Catalog.writable["1.1"]?.values?.contains(4) ?? false)
    }

    func testRideRecordsNumbers() {
        let recs = Catalog.rideRecords("02400044010601600000000000000000", unitMult: 1.0)
        XCTAssertEqual(recs.count, 1)
        XCTAssertEqual(recs[0].minutes, 24.0, accuracy: 0.001)
        XCTAssertEqual(recs[0].distance, 4.4, accuracy: 0.001)
        XCTAssertEqual(recs[0].avgSpeed, 10.6, accuracy: 0.001)
        XCTAssertEqual(recs[0].topSpeed, 16.0, accuracy: 0.001)
        XCTAssertFalse(recs[0].imperial)
        XCTAssertEqual(recs[0].dist, "4.4 km")
        let mi = Catalog.rideRecords("02400044010601600000000000000000", unitMult: 0.6213712)
        XCTAssertTrue(mi[0].imperial)
        XCTAssertEqual(mi[0].dist, "2.7 mi")
    }

    func testBatteryParsers() {
        let info = Catalog.batteryInfo("000028000100000303e8")
        XCTAssertEqual(info, BatteryInfo(energyKWh: 0.04, capacityAh: 1, deepDischarges: 0))
        XCTAssertNil(Catalog.batteryInfo("zz"))
        let none = Catalog.batteryExtremes("0000000000000000")
        XCTAssertNil(none?.extremeTemperatureAt)
        XCTAssertEqual(none?.chargingSeconds, 0)
        let ext = Catalog.batteryExtremes("190612083000003c")
        XCTAssertEqual(ext?.extremeTemperatureAt?.year, 2025)
        XCTAssertEqual(ext?.extremeTemperatureAt?.month, 6)
        XCTAssertEqual(ext?.extremeTemperatureAt?.day, 18)
        XCTAssertEqual(ext?.chargingSeconds, 60)
    }

    func testTireMaintenance() {
        XCTAssertEqual(Catalog.tireMaintenance("2030030"),
                       TireMaintenance(state: .off, intervalDays: 30, remainingDays: nil))
        XCTAssertEqual(Catalog.tireMaintenance("0030017"),
                       TireMaintenance(state: .active, intervalDays: 30, remainingDays: 17))
        XCTAssertEqual(Catalog.tireMaintenance("1030030"),
                       TireMaintenance(state: .due, intervalDays: 30, remainingDays: nil))
        XCTAssertEqual(Catalog.tireMaintenance("003065535"),
                       TireMaintenance(state: .active, intervalDays: 30, remainingDays: nil))
        XCTAssertEqual(Catalog.tireMaintenance("103065535")?.state, .due)
        XCTAssertEqual(Catalog.tireMaintenance("1090012")?.reminderOn, true)
        XCTAssertEqual(Catalog.tireMaintenance("2030030")?.reminderOn, false)
        for malformed in ["abc", "4030017", "003001", "003065536", "0٣00017", "0030000000"] {
            XCTAssertNil(Catalog.tireMaintenance(malformed))
        }
    }

    func testTireMaintenanceCommandsUseFourASCIIDigits() {
        XCTAssertEqual(TireMaintenance.Command.enable.payload(intervalDays: 9), Array("0009".utf8))
        XCTAssertEqual(TireMaintenance.Command.disable.payload(intervalDays: 30), Array("2030".utf8))
        XCTAssertEqual(TireMaintenance.Command.restart.payload(intervalDays: 60), Array("3060".utf8))
        XCTAssertEqual(TireMaintenance.Command.enable.payload(intervalDays: 999), Array("0999".utf8))
        for days in [-1, 0, 1000] {
            XCTAssertNil(TireMaintenance.Command.enable.payload(intervalDays: days))
        }
    }

    func testTireMaintenanceUsesTextProperty() {
        let due = Catalog.format(siid: 3, piid: 7, tcode: 10, value: Array("1030030".utf8))
        XCTAssertEqual(Catalog.tireMaintenance(due.raw)?.state, .due)
        XCTAssertEqual(due.text, "inspection due, interval 30 days")

        let incorrectType = Catalog.format(siid: 3, piid: 7, tcode: 5, value: Bytes.u32le(1_030_030))
        XCTAssertNil(Catalog.tireMaintenance(incorrectType.raw))
        XCTAssertEqual(incorrectType.text, "unavailable")
    }

    func testSessionNonceDerivation() {
        // encApp counter framing: first two bytes are the LE counter.
        let sk = (0..<64).map { UInt8($0) }
        let out = Spec.encApp(sk: sk, counter: 0x0102, frame: [0xaa])
        XCTAssertEqual(out[0], 0x02)
        XCTAssertEqual(out[1], 0x01)
    }
}
