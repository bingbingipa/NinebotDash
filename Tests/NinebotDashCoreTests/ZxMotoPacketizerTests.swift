import XCTest
@testable import NinebotDashCore

final class ZxMotoPacketizerTests: XCTestCase {
    func testVideoFrameUsesLittleEndianLengthAndTimestamp() {
        let frame = Data([0, 0, 0, 1, 0x65, 0xAA])
        let packet = ZxMotoPacketizer.video(annexB: frame, elapsedMilliseconds: 0x12345678)
        XCTAssertEqual(Array(packet.prefix(3)), [0xAA, 0xBB, 0xCC])
        XCTAssertEqual(packet[3], 0)
        XCTAssertEqual(Array(packet[8..<12]), [10, 0, 0, 0])
        XCTAssertEqual(Array(packet[12..<16]), [0x78, 0x56, 0x34, 0x12])
        XCTAssertEqual(packet.suffix(frame.count), frame)
    }

    func testMirrorStartAndDimensionNotification() {
        let start = ZxMotoPacketizer.mirrorStart(sourceWidth: 800, sourceHeight: 400)
        XCTAssertEqual(start[3], 4)
        XCTAssertEqual(Array(start[12..<16]), [0x90, 0x01, 0x20, 0x03])
        let dimensions = ZxMotoPacketizer.widthHeight(width: 800, height: 400)
        XCTAssertEqual(dimensions[3], 6)
        XCTAssertEqual(Array(dimensions[12..<16]), [0x20, 0x03, 0x90, 0x01])
    }

    func testStopPacketHasEmptyPayload() {
        let packet = ZxMotoPacketizer.stop()
        XCTAssertEqual(packet.count, 12)
        XCTAssertEqual(packet[3], 5)
        XCTAssertEqual(Array(packet[8..<12]), [0, 0, 0, 0])
    }
}
