import Foundation
import Network
import QuartzCore

final class FaceSender {
    struct Status {
        var message = "전송 꺼짐"
        var sentFPS = 0
        var frameAgeMS: Int = 0
    }
    let latest = LatestFaceFrame()
    var onStatus: ((Status) -> Void)?
    private let queue = DispatchQueue(label: "beuri.face.udp", qos: .userInteractive)
    private var connection: NWConnection?
    private var timer: DispatchSourceTimer?
    private var generation = 0
    private var inFlight = false
    private var sentAt: TimeInterval = 0
    private var nextReconnect: TimeInterval = 0
    private var reconnectDelay: TimeInterval = 0.5
    private var sentThisSecond = 0
    private var reportAt: TimeInterval = 0
    private var status = Status()
    private var address = ""
    private var port: UInt16 = 11111
    private var subject = "iPhone"
    private let device = "BeuriFace-" + UUID().uuidString

    static func validIPv4(_ address: String) -> Bool {
        let pieces = address.split(separator: ".", omittingEmptySubsequences: false)
        guard pieces.count == 4, pieces.allSatisfy({ UInt8($0) != nil }),
              let first = UInt8(pieces[0]), first > 0, first < 224 else { return false }
        return address != "255.255.255.255"
    }

    func start(address: String, port: UInt16, subject: String, fps: Int) {
        queue.async {
            self.stopOnQueue()
            self.address = address; self.port = port; self.subject = subject
            self.status = Status(message: "전송 준비 중")
            self.reconnectDelay = 0.5
            self.nextReconnect = 0
            self.reportAt = CACurrentMediaTime()
            self.connect()
            let timer = DispatchSource.makeTimerSource(queue: self.queue)
            timer.schedule(deadline: .now(), repeating: .nanoseconds(1_000_000_000 / max(1, fps)), leeway: .milliseconds(1))
            timer.setEventHandler { [weak self] in self?.tick() }
            self.timer = timer
            timer.resume()
        }
    }

    func stop() { queue.async { self.stopOnQueue(); self.report() } }

    private func stopOnQueue() {
        generation += 1
        timer?.cancel(); timer = nil
        connection?.cancel(); connection = nil
        latest.clear(); inFlight = false; sentThisSecond = 0
        status = Status()
    }

    private func connect() {
        generation += 1
        let current = generation
        connection?.cancel()
        inFlight = false
        guard let endpoint = NWEndpoint.Port(rawValue: port) else { return }
        let connection = NWConnection(host: NWEndpoint.Host(address), port: endpoint, using: .udp)
        self.connection = connection
        connection.stateUpdateHandler = { [weak self] state in
            guard let self, current == self.generation else { return }
            switch state {
            case .ready:
                self.status.message = "UDP 준비됨 · PC 수신은 PC에서 확인"
                self.reconnectDelay = 0.5
            case .waiting(let error):
                self.status.message = "네트워크 대기: \(error.localizedDescription)"
            case .failed(let error):
                self.status.message = "전송 오류: \(error.localizedDescription)"
                self.scheduleReconnect()
            default: break
            }
            self.report()
        }
        connection.start(queue: queue)
    }

    private func scheduleReconnect() {
        generation += 1
        connection?.cancel(); connection = nil; inFlight = false
        latest.clear()
        nextReconnect = CACurrentMediaTime() + reconnectDelay
        reconnectDelay = min(4, reconnectDelay * 2)
    }

    private func tick() {
        let now = CACurrentMediaTime()
        if now - reportAt >= 1 {
            status.sentFPS = sentThisSecond; sentThisSecond = 0; reportAt = now
            report()
        }
        if connection == nil {
            if now >= nextReconnect { connect() }
            return
        }
        // A stalled local send is discarded; old frames are never replayed later.
        if inFlight {
            if now - sentAt > 0.25 {
                status.message = "전송 지연 · 최신 프레임으로 재연결"
                scheduleReconnect(); report()
            }
            return
        }
        guard let connection, case .ready = connection.state,
              let frame = latest.take(now: now) else { return }
        do {
            let data = try LiveLinkPacket.encode(device: device, subject: subject, seconds: frame.elapsed,
                curves: frame.curves)
            status.frameAgeMS = Int(max(0, now - frame.capturedAt) * 1000)
            inFlight = true; sentAt = now
            let current = generation
            connection.send(content: data, completion: .contentProcessed { [weak self] error in
                guard let self, current == self.generation else { return }
                self.inFlight = false
                if let error {
                    self.status.message = "전송 오류: \(error.localizedDescription)"
                    self.scheduleReconnect(); self.report()
                } else {
                    self.sentThisSecond += 1
                }
            })
        } catch {
            status.message = "전송 설정을 확인해 주세요"; report()
        }
    }

    private func report() {
        let snapshot = status
        DispatchQueue.main.async { [weak self] in self?.onStatus?(snapshot) }
    }
}
