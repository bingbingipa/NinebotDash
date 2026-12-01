import Foundation
import Network

/// Serial TCP writer used by the ZxMoto video session. Protocol negotiation is owned by
/// the session layer; this type only manages one ordered byte stream and its lifecycle.
public final class ZxMotoTCPTransport: @unchecked Sendable {
    public enum TransportError: Error {
        case invalidAddress
        case notConnected
        case connectionFailed(String)
    }

    private let queue = DispatchQueue(label: "NinebotDash.zxmoto.tcp", qos: .userInitiated)
    private var connection: NWConnection?
    private var messageConnection: NWConnection?
    private var connected = false
    private var messageConnected = false
    private var stopped = false
    private var handshakeBuffer = Data()
    private var handshakeTimer: DispatchSourceTimer?
    private var handshakeAttempts = 0
    private var didNegotiate = false
    private var activateSent = false
    public var onState: ((String) -> Void)?
    public var onData: ((Data) -> Void)?
    public var onNegotiated: ((ZxMotoProfile) -> Void)?

    public init() {}

    public func start(host: String, port: UInt16 = 11111, sourceWidth: Int = 800, sourceHeight: Int = 400) {
        queue.async { [weak self] in
            guard let self else { return }
            self.stopOnQueue()
            guard let nwPort = NWEndpoint.Port(rawValue: port) else {
                self.onState?("ZxMoto 端口无效")
                return
            }
            let conn = NWConnection(host: NWEndpoint.Host(host), port: nwPort, using: .tcp)
            self.connection = conn
            self.stopped = false
            conn.stateUpdateHandler = { [weak self] state in
                guard let self else { return }
                self.queue.async {
                    guard self.connection === conn, !self.stopped else { return }
                    switch state {
                    case .ready:
                        self.connected = true
                        self.onState?("ZxMoto 视频通道 11111 已连接")
                        self.beginHandshake(conn: conn, sourceWidth: sourceWidth, sourceHeight: sourceHeight)
                        self.receiveNext(from: conn)
                    case .failed(let error):
                        self.connected = false
                        self.onState?("ZxMoto TCP 失败：\(error.localizedDescription)")
                    case .cancelled:
                        self.connected = false
                    default: break
                    }
                }
            }
            conn.start(queue: self.queue)
            self.startMessageChannel(host: host)
        }
    }

    private func beginHandshake(conn: NWConnection, sourceWidth: Int, sourceHeight: Int) {
        didNegotiate = false
        activateSent = false
        handshakeAttempts = 0
        handshakeTimer?.cancel()
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now(), repeating: .milliseconds(500))
        timer.setEventHandler { [weak self, weak conn] in
            guard let self, let conn, self.connection === conn, !self.stopped else { return }
            guard !self.didNegotiate else {
                self.handshakeTimer?.cancel()
                self.handshakeTimer = nil
                return
            }
            guard self.handshakeAttempts < 20 else {
                self.handshakeTimer?.cancel()
                self.handshakeTimer = nil
                self.onState?("ZxMoto 握手超时：仪表未返回 OK 参数")
                return
            }
            self.handshakeAttempts += 1
            let packet = ZxMotoPacketizer.mirrorStart(sourceWidth: sourceWidth, sourceHeight: sourceHeight)
            conn.send(content: packet, completion: .contentProcessed { [weak self] error in
                guard let self, let error else { return }
                self.queue.async { self.onState?("ZxMoto 镜像启动包发送失败：\(error.localizedDescription)") }
            })
        }
        handshakeTimer = timer
        timer.resume()
    }

    private func startMessageChannel(host: String) {
        guard let port = NWEndpoint.Port(rawValue: 11113) else { return }
        let message = NWConnection(host: NWEndpoint.Host(host), port: port, using: .tcp)
        messageConnection = message
        message.stateUpdateHandler = { [weak self] state in
            guard let self else { return }
            self.queue.async {
                guard self.messageConnection === message, !self.stopped else { return }
                switch state {
                case .ready:
                    self.messageConnected = true
                    self.onState?("ZxMoto 消息通道 11113 已连接")
                    self.sendTimeSyncOnQueue(message)
                    if self.didNegotiate { self.sendActivateOnMessageChannel() }
                case .failed(let error):
                    self.messageConnected = false
                    self.onState?("ZxMoto 消息通道失败：\(error.localizedDescription)")
                case .cancelled:
                    self.messageConnected = false
                default: break
                }
            }
        }
        message.start(queue: queue)
    }

    private func sendTimeSyncOnQueue(_ conn: NWConnection) {
        let zoneHours = TimeZone.current.secondsFromGMT() / 3600
        let json = "{\"fun\":\"time\",\"data\":{\"timeZone\":\"\(zoneHours)\",\"timestamp\":\"\(Int(Date().timeIntervalSince1970))\"}}"
        sendMessageJSONOnQueue(json, over: conn, failureLabel: "时间同步")
    }

    private func sendActivateOnMessageChannel() {
        guard !activateSent, messageConnected, let conn = messageConnection else { return }
        activateSent = true
        sendMessageJSONOnQueue("{\"type\":\"1\",\"fun\":\"activate\"}", over: conn, failureLabel: "激活消息")
    }

    private func sendMessageJSONOnQueue(_ json: String, over conn: NWConnection, failureLabel: String) {
        let payload = Data(json.utf8)
        var frame = Data([0x45, 0x59])
        appendBigEndian(UInt32(payload.count), to: &frame)
        appendBigEndian(0, to: &frame)
        frame.append(payload)
        conn.send(content: frame, completion: .contentProcessed { [weak self] error in
            guard let self, let error else { return }
            self.queue.async { self.onState?("ZxMoto \(failureLabel)发送失败：\(error.localizedDescription)") }
        })
    }

    private func appendBigEndian(_ value: UInt32, to data: inout Data) {
        data.append(UInt8(truncatingIfNeeded: value >> 24))
        data.append(UInt8(truncatingIfNeeded: value >> 16))
        data.append(UInt8(truncatingIfNeeded: value >> 8))
        data.append(UInt8(truncatingIfNeeded: value))
    }

    /// Sends one complete protocol packet in order; callers must packetize before calling.
    public func send(_ packet: Data, completion: ((Error?) -> Void)? = nil) {
        queue.async { [weak self] in
            guard let self, !self.stopped, self.connected, let conn = self.connection else {
                completion?(TransportError.notConnected)
                return
            }
            conn.send(content: packet, completion: .contentProcessed { error in
                completion?(error)
            })
        }
    }

    /// Sends a framed time/control payload only on TCP 11113.
    public func sendMessage(_ payload: Data, completion: ((Error?) -> Void)? = nil) {
        queue.async { [weak self] in
            guard let self, !self.stopped, self.messageConnected, let conn = self.messageConnection else {
                completion?(TransportError.notConnected)
                return
            }
            conn.send(content: payload, completion: .contentProcessed { error in completion?(error) })
        }
    }

    public func stop() { queue.async { [weak self] in self?.stopOnQueue() } }

    private func receiveNext(from conn: NWConnection) {
        conn.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { [weak self, weak conn] data, _, isComplete, error in
            guard let self, let conn else { return }
            self.queue.async {
                guard self.connection === conn, !self.stopped else { return }
                if let data, !data.isEmpty { self.consumeVideoBytes(data) }
                if let error {
                    self.connected = false
                    self.onState?("ZxMoto TCP 接收失败：\(error.localizedDescription)")
                    return
                }
                if isComplete {
                    self.connected = false
                    self.onState?("ZxMoto TCP 对端已关闭")
                    return
                }
                self.receiveNext(from: conn)
            }
        }
    }

    private func consumeVideoBytes(_ data: Data) {
        handshakeBuffer.append(data)
        guard handshakeBuffer.count >= 2 else { return }
        if handshakeBuffer.prefix(2) == Data("OK".utf8) {
            guard handshakeBuffer.count >= 13 else { return }
            let reply = handshakeBuffer.prefix(13)
            let bytes = Array(reply)
            let w = Int(bytes[4]) | (Int(bytes[5]) << 8)
            let h = Int(bytes[6]) | (Int(bytes[7]) << 8)
            let fps = Int(bytes[8])
            let kbps = Int(bytes[9]) | (Int(bytes[10]) << 8)
            let negotiated = ZxMotoProfile.negotiated(
                width: w, height: h, fps: fps, bitrate: kbps * 1_000
            )
            handshakeBuffer.removeFirst(13)
            didNegotiate = true
            handshakeTimer?.cancel()
            handshakeTimer = nil
            onNegotiated?(negotiated)
            sendActivateOnMessageChannel()
            onState?("ZxMoto 已协商：\(negotiated.width)×\(negotiated.height) @ \(negotiated.fps) FPS")
        }
        if !handshakeBuffer.isEmpty {
            let pending = handshakeBuffer
            handshakeBuffer.removeAll(keepingCapacity: true)
            onData?(pending)
        }
    }

    private func stopOnQueue() {
        let shouldSendStop = didNegotiate
        handshakeTimer?.cancel()
        handshakeTimer = nil
        handshakeAttempts = 0
        didNegotiate = false
        activateSent = false
        handshakeBuffer.removeAll(keepingCapacity: false)
        stopped = true
        connected = false
        messageConnected = false
        if let active = connection, shouldSendStop {
            active.send(content: ZxMotoPacketizer.stop(), completion: .contentProcessed { _ in active.cancel() })
        } else {
            connection?.cancel()
        }
        connection?.stateUpdateHandler = nil
        connection = nil
        messageConnection?.stateUpdateHandler = nil
        messageConnection?.cancel()
        messageConnection = nil
    }

    deinit { stop() }
}
