import AVFoundation
import CoreVideo
import Foundation
import VideoToolbox

/// Encodes rendered dashboard buffers with the display-negotiated settings and sends
/// Annex-B H.264 packets over the ZxMoto video TCP channel.
public final class ZxMotoVideoOutput: @unchecked Sendable {
    private let queue = DispatchQueue(label: "NinebotDash.zxmoto.video", qos: .userInitiated)
    private let transport: ZxMotoTCPTransport
    private let scaler = NinebotFrameScaler()
    private var encoder: NinebotH264Encoder?
    private var profile: ZxMotoProfile = .fiveInch500RR
    private var startedAt = ProcessInfo.processInfo.systemUptime
    private var frameIndex: Int64 = 0
    private var active = false

    public init(transport: ZxMotoTCPTransport = ZxMotoTCPTransport()) {
        self.transport = transport
        transport.onNegotiated = { [weak self] negotiated in
            self?.queue.async { self?.configureEncoder(negotiated) }
        }
    }

    public var onState: ((String) -> Void)? {
        get { transport.onState }
        set { transport.onState = newValue }
    }

    public func start(host: String) {
        queue.async { [weak self] in
            guard let self else { return }
            self.active = true
            self.startedAt = ProcessInfo.processInfo.systemUptime
            self.frameIndex = 0
            self.transport.start(host: host)
        }
    }

    public func submitFrame(_ source: CVPixelBuffer) {
        queue.async { [weak self] in
            guard let self, self.active, self.encoder != nil else { return }
            guard let scaled = self.scaler.scalePixelBuffer(source, toWidth: self.profile.width, height: self.profile.height) else { return }
            let pts = CMTime(value: self.frameIndex, timescale: CMTimeScale(max(1, self.profile.fps)))
            self.frameIndex += 1
            do {
                try self.encoder?.encode(scaled, pts: pts, forceKeyframe: self.frameIndex == 1)
            } catch {
                self.transport.onState?("ZxMoto 视频编码失败：\(error.localizedDescription)")
            }
        }
    }

    public func stop() {
        queue.async { [weak self] in
            guard let self else { return }
            self.active = false
            self.encoder?.flush()
            self.encoder?.invalidate()
            self.encoder = nil
            self.transport.stop()
        }
    }

    private func configureEncoder(_ negotiated: ZxMotoProfile) {
        guard active else { return }
        encoder?.invalidate()
        profile = negotiated
        do {
            encoder = try NinebotH264Encoder(width: negotiated.width, height: negotiated.height,
                                             fps: negotiated.fps, bitrate: negotiated.bitrate) { [weak self] result in
                guard let self else { return }
                switch result {
                case .success(let frame):
                    let elapsed = UInt32(clamping: Int((ProcessInfo.processInfo.systemUptime - self.startedAt) * 1_000))
                    self.transport.send(ZxMotoPacketizer.video(annexB: frame.annexB, elapsedMilliseconds: elapsed))
                case .failure(let error):
                    if !(error is NinebotEncoderError) { self.transport.onState?("ZxMoto 编码回调失败：\(error.localizedDescription)") }
                }
            }
            onState?("ZxMoto H.264 编码器就绪：\(negotiated.width)×\(negotiated.height) @ \(negotiated.fps) FPS")
        } catch {
            encoder = nil
            onState?("ZxMoto H.264 编码器创建失败：\(error.localizedDescription)")
        }
    }
}
