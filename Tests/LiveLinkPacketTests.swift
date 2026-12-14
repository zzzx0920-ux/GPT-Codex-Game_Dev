import XCTest
@testable import BeuriFaceCore

final class LiveLinkPacketTests: XCTestCase {
    func testCompatibleEnvelopeAndOnlySupportedCurves() throws {
        let data = try LiveLinkPacket.encode(device: "device", subject: "iPhone", seconds: 2.25,
            curves: ["EyeBlinkLeft": 0.25, "EyeBlinkRight": 0.75, "JawOpen": 0.5,
                     "MouthSmileLeft": 0.6, "BrowInnerUp": 0.4, "TongueOut": 1, "HeadYaw": 1])
        let bytes = [UInt8](data)
        func word(_ index: Int) -> UInt32 {
            (UInt32(bytes[index]) << 24) | (UInt32(bytes[index+1]) << 16) |
            (UInt32(bytes[index+2]) << 8) | UInt32(bytes[index+3])
        }
        XCTAssertEqual(bytes[0], 6)
        XCTAssertEqual(word(1), 6)
        XCTAssertEqual(String(bytes: bytes[5..<11], encoding: .utf8), "device")
        XCTAssertEqual(word(11), 6)
        XCTAssertEqual(String(bytes: bytes[15..<21], encoding: .utf8), "iPhone")
        XCTAssertEqual(word(21), 135)
        XCTAssertEqual(word(25), 0)
        XCTAssertEqual(word(29), 60)
        XCTAssertEqual(word(33), 1)
        XCTAssertEqual(bytes[37], 61)
        XCTAssertEqual(bytes.count, 282)
        XCTAssertEqual(Float(bitPattern: word(38)), 0.25)
        XCTAssertEqual(Float(bitPattern: word(38+7*4)), 0.75)
        XCTAssertEqual(Float(bitPattern: word(38+17*4)), 0.5)
        XCTAssertEqual(Float(bitPattern: word(38+23*4)), 0.6)
        XCTAssertEqual(Float(bitPattern: word(38+43*4)), 0.4)
        for index in [1, 2, 3, 4, 8, 9, 10, 11, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60] {
            XCTAssertEqual(word(38+index*4), 0, "Unused gaze/tongue/head channels stay zero")
        }
        XCTAssertEqual(LiveLinkPacket.activeIndices.count, 31)
    }

    func testNamesAndFiniteValues() throws {
        XCTAssertThrowsError(try LiveLinkPacket.encode(device: "", subject: "iPhone", seconds: 0, curves: [:]))
        XCTAssertThrowsError(try LiveLinkPacket.encode(device: "d", subject: "iPhone", seconds: .nan, curves: [:]))
        XCTAssertThrowsError(try LiveLinkPacket.encode(device: "d", subject: String(repeating: "x", count: 129), seconds: 0, curves: [:]))
        let safe = try LiveLinkPacket.encode(device: "d", subject: "s", seconds: 0,
            curves: ["JawOpen": .nan, "EyeBlinkLeft": -3, "EyeBlinkRight": 4])
        let expected = try LiveLinkPacket.encode(device: "d", subject: "s", seconds: 0,
            curves: ["JawOpen": 0, "EyeBlinkLeft": 0, "EyeBlinkRight": 1])
        XCTAssertEqual(safe, expected)
        XCTAssertNoThrow(try LiveLinkPacket.encode(device: "베우리", subject: "얼굴", seconds: 0, curves: [:]))
    }

    func testNoAccumulatedFramesAndExpiredFramesAreDropped() {
        let slot = LatestFaceFrame()
        for i in 0..<10000 {
            slot.replace(with: FaceFrame(capturedAt: 100, elapsed: Double(i), curves: ["JawOpen": Float(i)]))
        }
        XCTAssertEqual(slot.take(now: 100.01)?.elapsed, 9999)
        XCTAssertNil(slot.take(now: 100.02))
        slot.replace(with: FaceFrame(capturedAt: 100, elapsed: 1, curves: [:]))
        XCTAssertNil(slot.take(now: 100.2))
        slot.replace(with: FaceFrame(capturedAt: 100, elapsed: 1, curves: [:]))
        slot.clear()
        XCTAssertNil(slot.take(now: 100.01))
    }
}
