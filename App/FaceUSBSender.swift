import Foundation
import Network
import QuartzCore

// PC requests one current frame at a time over Apple's USB port forwarding.
// Loopback binding prevents exposing facial data on the Wi-Fi network.
final class FaceUSBSender {
    let latest = LatestFaceFrame()
    var onStatus: ((FaceSender.Status) -> Void)?
    private let queue = DispatchQueue(label: "beuri.face.usb", qos: .userInteractive)
    private var listener: NWListener?
    private var client: NWConnection?
    private var generation = 0
    private var subject = "iPhone"
    private let device = "BeuriUSB-" + UUID().uuidString
    private var interval: Double = 1 / 30
    private var lastSent: Double = 0
    private var reportAt: Double = 0
    private var count = 0
    private var status = FaceSender.Status()

    func start(subject: String, fps: Int) {
        queue.async {
            self.stopOnQueue()
            self.subject = subject
            self.interval = 1 / Double(max(1, fps))
            self.lastSent = 0; self.reportAt = CACurrentMediaTime(); self.count = 0
            let current = self.generation
            do {
                let tcp = NWProtocolTCP.Options()
                tcp.noDelay = true
                let parameters = NWParameters(tls: nil, tcp: tcp)
                parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: 22222)
                let listener = try NWListener(using: parameters)
                self.listener = listener
                listener.stateUpdateHandler = { [weak self] state in
                    guard let self, current == self.generation else { return }
                    switch state {
                    case .ready: self.status.message = "USB 준비됨 · PC의 베우리 USB 연결을 실행하세요"
                    case .failed(let error): self.status.message = "USB 준비 실패: \(error.localizedDescription)"
                    default: break
                    }
                    self.report()
                }
                listener.newConnectionHandler = { [weak self] connection in
                    guard let self, current == self.generation, self.client == nil else {
                        connection.cancel(); return
                    }
                    self.latest.clear()
                    self.client = connection
                    connection.stateUpdateHandler = { [weak self, weak connection] state in
                        guard let self, let connection, self.client === connection else { return }
                        switch state {
                        case .ready:
                            self.status.message = "USB PC 연결됨"
                            self.report(); self.receiveRequest(connection)
                        case .failed, .cancelled: self.drop(connection)
                        default: break
                        }
                    }
                    connection.start(queue: self.queue)
                }
                listener.start(queue: self.queue)
            } catch {
                self.status.message = "USB 준비 실패: \(error.localizedDescription)"
                self.report()
            }
        }
    }

    func stop() { queue.async { self.stopOnQueue(); self.report() } }
    private func stopOnQueue() {
        generation += 1
        client?.cancel(); client = nil
        listener?.cancel(); listener = nil
        latest.clear(); status = FaceSender.Status()
    }
    private func drop(_ connection: NWConnection) {
        guard client === connection else { return }
        client = nil; connection.cancel(); latest.clear()
        status.sentFPS = 0
        status.message = "USB 연결 대기 · 케이블과 PC 수신 도구를 확인하세요"
        report()
    }
    private func receiveRequest(_ connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1) { [weak self, weak connection] data, _, done, error in
            guard let self, let connection, self.client === connection else { return }
            guard error == nil, !done, data == Data([1]) else { self.drop(connection); return }
            let now = CACurrentMediaTime()
            var packet = Data()
            if now - self.lastSent >= self.interval, let frame = self.latest.take(now: now) {
                packet = (try? LiveLinkPacket.encode(device: self.device, subject: self.subject,
                    seconds: frame.elapsed, curves: frame.curves)) ?? Data()
                self.status.frameAgeMS = Int(max(0, now - frame.capturedAt) * 1000)
                self.lastSent = now
                if !packet.isEmpty { self.count += 1 }
            }
            var size = UInt32(packet.count).bigEndian
            var reply = withUnsafeBytes(of: &size) { Data($0) }
            reply.append(packet)
            if now - self.reportAt >= 1 {
                self.status.sentFPS = self.count; self.count = 0; self.reportAt = now
                self.report()
            }
            connection.send(content: reply, completion: .contentProcessed { [weak self, weak connection] error in
                guard let self, let connection, self.client === connection else { return }
                if error != nil { self.drop(connection) }
                else { self.receiveRequest(connection) }
            })
        }
    }
    private func report() {
        let snapshot = status
        DispatchQueue.main.async { [weak self] in self?.onStatus?(snapshot) }
    }
}
