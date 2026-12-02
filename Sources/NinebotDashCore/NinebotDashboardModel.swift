import Foundation

/// Transport and codec mode used by each Ninebot TFT dashboard hardware family.
public enum NinebotTransportCodec: String, Codable, Sendable {
    /// 5-inch TFT: Annex-B H.264 Baseline over RTP/UDP 5012 (1380B payload) + 20B RTCP APP heartbeat on 5013.
    case h264UDP
    /// 4.3-inch TFT: Frame-by-frame JPEG q80 over RTP/UDP 5012 (1400B payload, SSRC) + 16B "mpv" heartbeat on 5013.
    case jpegUDP
    /// 7-inch TFT: Annex-B H.264 Baseline 3.1 RTP packets wrapped in KCP over UDP 5012 + 24B conv heartbeat on 5013.
    case h264KCP
}

/// Supported Ninebot dashboard screen profiles (aligned with `xmz28/CarWithin`).
/// Defaults to `.fiveInch` (848x480) to keep zero overhead and full backward compatibility.
public enum NinebotDashboardModel: String, CaseIterable, Codable, Identifiable, Sendable {
    case fiveInch = "5inch"
    case fourThreeInch = "4.3inch"
    case sevenInch = "7inch"

    public var id: String { rawValue }

    public var brand: DashboardBrand {
        .ninebot
    }

    public var screenSize: DashboardScreenSize {
        switch self {
        case .fiveInch: return .fiveInch
        case .fourThreeInch: return .fourThreeInch
        case .sevenInch: return .sevenInch
        }
    }

    public var displayName: String {
        switch self {
        case .fiveInch: return "张雪 500RR 5 寸"
        case .fourThreeInch: return "九号 4.3 寸（实验）"
        case .sevenInch: return "九号 7 寸（实验）"
        }
    }

    public var shortBadge: String {
        switch self {
        case .fiveInch: return "5 寸"
        case .fourThreeInch: return "4.3 寸"
        case .sevenInch: return "7 寸"
        }
    }

    public var shortActionTitle: String {
        switch self {
        case .fiveInch: return "张雪 500RR 仪表"
        case .fourThreeInch: return "九号 4.3 寸仪表"
        case .sevenInch: return "九号 7 寸仪表"
        }
    }

    public var width: Int {
        switch self {
        case .fiveInch: return 848
        case .fourThreeInch: return 480
        case .sevenInch: return 1024
        }
    }

    public var height: Int {
        switch self {
        case .fiveInch: return 480
        case .fourThreeInch: return 272
        case .sevenInch: return 600
        }
    }

    public var codec: NinebotTransportCodec {
        switch self {
        case .fiveInch: return .h264UDP
        case .fourThreeInch: return .jpegUDP
        case .sevenInch: return .h264KCP
        }
    }

    /// Default AP gateway IPv4 when connecting over Wi-Fi hotspot (CarWithin verified defaults).
    public var defaultIP: String {
        switch self {
        case .fiveInch: return "192.168.1.1"
        case .fourThreeInch: return "192.168.169.1"
        case .sevenInch: return "192.168.1.1"
        }
    }

    public var maxFps: Int {
        switch self {
        case .fiveInch: return 30
        case .fourThreeInch: return 10
        case .sevenInch: return 25
        }
    }

    public var recommendedFps: Int {
        switch self {
        case .fiveInch: return 15
        case .fourThreeInch: return 10
        case .sevenInch: return 20
        }
    }

    public var specSummary: String {
        switch self {
        case .fiveInch:
            return "张雪 500RR 5 寸 · H.264 视频输出"
        case .fourThreeInch:
            return "实验支持 · 原生紧凑自适应显示"
        case .sevenInch:
            return "实验支持 · 原生大屏宽幅显示"
        }
    }

    /// Canonical screen resolution and native overlay keep-out topology for offscreen theme rendering.
    public var screenProfile: DashScreenProfile {
        switch self {
        case .fiveInch: return .fiveInch
        case .fourThreeInch: return .fourThreeInch
        case .sevenInch: return .sevenInch
        }
    }

    /// Returns true if `ip` matches any dashboard model's built-in AP or P2P Direct default IP, so switching models
    /// can safely switch default IP (`192.168.1.1` <-> `192.168.169.1` <-> `192.168.49.1`) without clobbering custom user IPs.
    public static func isKnownDefaultIP(_ ip: String) -> Bool {
        let trimmed = ip.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || trimmed == "192.168.49.1" || allCases.contains { $0.defaultIP == trimmed }
    }

    /// Recommended H.264 target bitrate for the given model and FPS (0 for JPEG-only 4.3-inch).
    /// Sized for H.264 Baseline (CAVLC) crisp HUD typography & live themes while staying well inside
    /// Ninebot's 2.4 GHz Wi-Fi budget with paced 1.5s IDR intervals.
    public func recommendedBitrate(forFps fps: Int) -> Int {
        switch self {
        case .fiveInch:
            switch fps {
            case ...13: return 750_000
            case 14...17: return 900_000
            case 18...22: return 1_100_000
            case 23...27: return 1_300_000
            default: return 1_450_000
            }
        case .fourThreeInch:
            return 0
        case .sevenInch:
            switch fps {
            case ...15: return 1_350_000
            case 16...20: return 1_700_000
            default: return 2_100_000
            }
        }
    }

    /// Computes a centered AspectFit destination rectangle inside `targetWidth x targetHeight`
    /// so `848x480` master renders never stretch circular dials on 4.3-inch or 7-inch displays.
    public static func aspectFitRect(
        sourceWidth: Int,
        sourceHeight: Int,
        targetWidth: Int,
        targetHeight: Int
    ) -> (x: Double, y: Double, width: Double, height: Double) {
        guard sourceWidth > 0, sourceHeight > 0, targetWidth > 0, targetHeight > 0 else {
            return (0, 0, Double(max(0, targetWidth)), Double(max(0, targetHeight)))
        }
        let sw = Double(sourceWidth)
        let sh = Double(sourceHeight)
        let tw = Double(targetWidth)
        let th = Double(targetHeight)
        let scale = min(tw / sw, th / sh)
        let dw = sw * scale
        let dh = sh * scale
        return ((tw - dw) * 0.5, (th - dh) * 0.5, dw, dh)
    }
}
