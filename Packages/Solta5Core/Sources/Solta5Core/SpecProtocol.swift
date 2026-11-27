import Foundation

/// MIoT-spec framing + session crypto — the Swift port of `mobile/pwa/js/spec.js`
/// (GET op=2 / SET op=0, and the corrected SET-response parser).
public enum Spec {
    public static let chWrite: UInt16 = 0x001a
    public static let chNotify: UInt16 = 0x001b
    public static let specChannel = 0 // confirmed by sniff

    public struct Request {
        public let siid: Int
        public let piid: Int
        public let typeCode: Int
        public let value: [UInt8]?
        public init(siid: Int, piid: Int, typeCode: Int = 0, value: [UInt8]? = nil) {
            self.siid = siid; self.piid = piid; self.typeCode = typeCode; self.value = value
        }
    }

    public struct ParsedObject: Sendable {
        public let siid: Int
        public let piid: Int
        public let status: Int
        public let tcode: Int?
        public let value: [UInt8]?
    }

    public enum Decoded: Equatable {
        case int(Int64)
        case double(Double)
        case string(String)
        case none
    }

    /// op: 2 = GET, 0 = SET, 5 = ACTION.
    public static func buildFrame(_ objects: [Request], tid: Int = 1, op: Int = 2) -> [UInt8] {
        var body = [UInt8]()
        for o in objects {
            let vlen = o.value?.count ?? 0
            let tl = (((o.typeCode & 0xf) << 12) | (vlen & 0xfff)) & 0xffff
            body.append(UInt8(o.siid & 0xff))
            body.append(contentsOf: Bytes.u16le(o.piid & 0xffff))
            body.append(contentsOf: Bytes.u16le(tl))
            if let v = o.value { body.append(contentsOf: v) }
        }
        let total = 6 + body.count
        var header = Bytes.u16le((total | 0x2000) & 0xffff)
        header.append(contentsOf: Bytes.u16le(tid & 0xffff))
        header.append(UInt8(op & 0xff))
        header.append(UInt8(objects.count & 0xff))
        return header + body
    }

    /// GET response: [siid][piid u16][status u16] + (if status==0) [tl u16][value].
    public static func parsePayload(_ pt: [UInt8]) -> (objects: [ParsedObject], op: Int?) {
        guard pt.count >= 6 else { return ([], nil) }
        let op = Int(pt[4])
        let count = Int(pt[5])
        var off = 6
        var objects = [ParsedObject]()
        for _ in 0..<count {
            if off + 5 > pt.count { break }
            let siid = Int(pt[off])
            let piid = Bytes.readU16le(pt, off + 1)
            let status = Bytes.readU16le(pt, off + 3)
            if status != 0 {
                objects.append(ParsedObject(siid: siid, piid: piid, status: status, tcode: nil, value: nil))
                off += 5
                continue
            }
            if off + 7 > pt.count { break }
            let tl = Bytes.readU16le(pt, off + 5)
            let tcode = tl >> 12
            let vlen = tl & 0x0fff
            let end = off + 7 + vlen
            guard end <= pt.count else { break }
            let value = Array(pt[(off + 7)..<end])
            off += 7 + vlen
            objects.append(ParsedObject(siid: siid, piid: piid, status: 0, tcode: tcode, value: value))
        }
        return (objects, op)
    }

    /// Firmware 0015 property report (op=4). Unlike GET replies, reports have no status word.
    public static func parsePush(_ frame: [UInt8]) -> [ParsedObject] {
        guard frame.count >= 6, frame[4] == 4 else { return [] }
        var offset = 6
        var properties: [ParsedObject] = []
        for _ in 0..<Int(frame[5]) {
            guard offset + 5 <= frame.count else { return [] }
            let typeAndLength = Bytes.readU16le(frame, offset + 3)
            let start = offset + 5
            let end = start + (typeAndLength & 0x0fff)
            guard end <= frame.count else { return [] }
            properties.append(ParsedObject(siid: Int(frame[offset]), piid: Bytes.readU16le(frame, offset + 1),
                                           status: 0, tcode: typeAndLength >> 12, value: Array(frame[start..<end])))
            offset = end
        }
        return properties
    }

    /// SET ack: each object is ALWAYS exactly 5 bytes (siid+piid+status), even when
    /// status==0 — the value is not echoed back (unlike GET). Mixing the two parsers
    /// loses the object. See the note in `spec.js`.
    public static func parseSetResponse(_ pt: [UInt8]) -> (objects: [ParsedObject], op: Int?) {
        guard pt.count >= 6 else { return ([], nil) }
        let op = Int(pt[4])
        let count = Int(pt[5])
        var off = 6
        var objects = [ParsedObject]()
        for _ in 0..<count {
            if off + 5 > pt.count { break }
            let siid = Int(pt[off])
            let piid = Bytes.readU16le(pt, off + 1)
            let status = Bytes.readU16le(pt, off + 3)
            objects.append(ParsedObject(siid: siid, piid: piid, status: status, tcode: nil, value: nil))
            off += 5
        }
        return (objects, op)
    }

    public static func decodeValue(tcode: Int?, _ val: [UInt8]?) -> Decoded {
        guard let tcode = tcode, let val = val, !val.isEmpty else { return .none }
        if tcode == 9 {
            guard val.count == 4 else { return .none }
            let bits = Bytes.readU32le(val, 0)
            return .double(Double(Float(bitPattern: bits)))
        }
        if tcode == 10 {
            return .string(String(decoding: val, as: UTF8.self))
        }
        guard val.count <= 8 else { return .none }
        let signed = (tcode == 2 || tcode == 4 || tcode == 6 || tcode == 8)
        var n: UInt64 = 0
        var i = val.count - 1
        while i >= 0 {
            n = (n << 8) | UInt64(val[i])
            i -= 1
        }
        if signed {
            let bitsCount = val.count * 8
            if bitsCount < 64 {
                let signBit: UInt64 = 1 << (bitsCount - 1)
                if (n & signBit) != 0 {
                    let mask = (UInt64(1) << bitsCount) - 1
                    let magnitude = (~n &+ 1) & mask
                    return .int(-Int64(magnitude))
                }
            }
        }
        return .int(Int64(bitPattern: n))
    }

    // MARK: - Session encryption of a spec frame

    public static func encApp(sk: [UInt8], counter: UInt32, frame: [UInt8]) -> [UInt8] {
        var nonce = Array(sk[36..<40])
        nonce.append(contentsOf: [0, 0, 0, 0])
        nonce.append(contentsOf: Bytes.u32le(counter))
        let ct = CCM.encrypt(key: Array(sk[16..<32]), nonce: nonce, plaintext: frame, tagLength: 4)
        return Bytes.u16le(Int(counter & 0xffff)) + ct
    }

    public static func decDev(sk: [UInt8], counter: UInt32, ciphertext: [UInt8]) -> [UInt8]? {
        var nonce = Array(sk[32..<36])
        nonce.append(contentsOf: [0, 0, 0, 0])
        nonce.append(contentsOf: Bytes.u32le(counter))
        return CCM.decrypt(key: Array(sk[0..<16]), nonce: nonce, ciphertextAndTag: ciphertext, tagLength: 4)
    }
}
