import Foundation

/// Binary framing used by the ZxMoto 5-inch TFT video channel.
/// The payload layout follows the protocol used by CarWithin's verified 500RR output.
public enum ZxMotoPacketizer {
    public static let header: [UInt8] = [0xAA, 0xBB, 0xCC]

    public enum Function: UInt8, Sendable {
        case video = 0
        case mirrorSize = 4
        case stop = 5
        case widthHeight = 6
    }

    /// Creates AA BB CC + function + reserved[4] + LE32 payload length + payload.
    public static func packet(function: Function, payload: Data = Data()) -> Data {
        var result = Data(header)
        result.append(function.rawValue)
        result.append(contentsOf: [0, 0, 0, 0])
        result.append(littleEndian(UInt32(payload.count)))
        result.append(payload)
        return result
    }

    /// Announces the source dimensions using the protocol's short landscape pair.
    public static func mirrorStart(sourceWidth: Int, sourceHeight: Int, fallback: ZxMotoProfile = .fiveInch500RR) -> Data {
        let width = sourceWidth > 0 ? sourceWidth : fallback.width
        let height = sourceHeight > 0 ? sourceHeight : fallback.height
        var payload = Data()
        payload.append(littleEndian(UInt16(min(width, height))))
        payload.append(littleEndian(UInt16(max(width, height))))
        return packet(function: .mirrorSize, payload: payload)
    }

    public static func widthHeight(width: Int, height: Int) -> Data {
        var payload = Data()
        payload.append(littleEndian(UInt16(width)))
        payload.append(littleEndian(UInt16(height)))
        return packet(function: .widthHeight, payload: payload)
    }

    /// Video payload starts with elapsed milliseconds since the negotiated session began.
    public static func video(annexB: Data, elapsedMilliseconds: UInt32) -> Data {
        var payload = littleEndian(elapsedMilliseconds)
        payload.append(annexB)
        return packet(function: .video, payload: payload)
    }

    public static func stop() -> Data { packet(function: .stop) }

    private static func littleEndian(_ value: UInt16) -> Data {
        Data([UInt8(truncatingIfNeeded: value), UInt8(truncatingIfNeeded: value >> 8)])
    }

    private static func littleEndian(_ value: UInt32) -> Data {
        Data([UInt8(truncatingIfNeeded: value), UInt8(truncatingIfNeeded: value >> 8),
              UInt8(truncatingIfNeeded: value >> 16), UInt8(truncatingIfNeeded: value >> 24)])
    }
}
