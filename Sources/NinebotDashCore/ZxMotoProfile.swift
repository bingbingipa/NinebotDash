import Foundation

/// Negotiated video settings for the 5-inch Zhangxue 500RR display.
/// The static profile is a fallback only; values returned by the display handshake take precedence.
public struct ZxMotoProfile: Equatable, Sendable {
    public let width: Int
    public let height: Int
    public let fps: Int
    public let bitrate: Int

    public init(width: Int, height: Int, fps: Int, bitrate: Int) {
        self.width = width
        self.height = height
        self.fps = fps
        self.bitrate = bitrate
    }

    public static let fiveInch500RR = ZxMotoProfile(
        width: 800,
        height: 400,
        fps: 30,
        bitrate: 4_000_000
    )

    /// Validates and sanitizes display-negotiated settings, falling back per field.
    public static func negotiated(
        width: Int,
        height: Int,
        fps: Int,
        bitrate: Int,
        fallback: ZxMotoProfile = .fiveInch500RR
    ) -> ZxMotoProfile {
        let validWidth = (240...1920).contains(width) ? width - (width % 2) : fallback.width
        let validHeight = (240...1080).contains(height) ? height - (height % 2) : fallback.height
        let validFPS = (10...60).contains(fps) ? fps : fallback.fps
        let validBitrate = (200_000...20_000_000).contains(bitrate) ? bitrate : fallback.bitrate
        return ZxMotoProfile(width: validWidth, height: validHeight, fps: validFPS, bitrate: validBitrate)
    }
}
