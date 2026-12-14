import ARKit
import AVFoundation
import Combine
import QuartzCore
import UIKit

final class FaceCapture: NSObject, ObservableObject, ARSessionDelegate {
    let session = ARSession()
    @Published var running = false
    @Published var tracking = "시작을 누르면 카메라가 켜집니다"
    @Published var network = FaceSender.Status()
    @Published var values: [Float] = [0, 0, 0]
    @Published var host = UserDefaults.standard.string(forKey: "pcIP") ?? "192.168.0.5"
    @Published var port = UserDefaults.standard.string(forKey: "pcPort") ?? "11111"
    @Published var subject = UserDefaults.standard.string(forKey: "subject") ?? "iPhone"
    @Published var fps = 30
    @Published var useUSB = UserDefaults.standard.object(forKey: "useUSB") as? Bool ?? true
    private let captureQueue = DispatchQueue(label: "beuri.face.capture", qos: .userInteractive)
    private let sender = FaceSender()
    private let usbSender = FaceUSBSender()
    private var frameSlot = LatestFaceFrame() // captureQueue owns the slot selection.
    private var captureEnabled = false // Only used on captureQueue.
    private var firstTimestamp: TimeInterval?
    private var lastUI: TimeInterval = 0
    private var wantsRunning = false // Main-thread state.
    private var foreground = true
    private var requestID = 0
    private static let channels: [String: ARFaceAnchor.BlendShapeLocation] = [
        "EyeBlinkLeft": .eyeBlinkLeft, "EyeSquintLeft": .eyeSquintLeft,
        "EyeBlinkRight": .eyeBlinkRight, "EyeSquintRight": .eyeSquintRight,
        "JawLeft": .jawLeft, "JawRight": .jawRight, "JawOpen": .jawOpen,
        "MouthClose": .mouthClose, "MouthFunnel": .mouthFunnel, "MouthPucker": .mouthPucker,
        "MouthLeft": .mouthLeft, "MouthRight": .mouthRight,
        "MouthSmileLeft": .mouthSmileLeft, "MouthSmileRight": .mouthSmileRight,
        "MouthDimpleLeft": .mouthDimpleLeft, "MouthDimpleRight": .mouthDimpleRight,
        "MouthStretchLeft": .mouthStretchLeft, "MouthStretchRight": .mouthStretchRight,
        "MouthRollLower": .mouthRollLower, "MouthRollUpper": .mouthRollUpper,
        "MouthShrugLower": .mouthShrugLower, "MouthShrugUpper": .mouthShrugUpper,
        "MouthLowerDownLeft": .mouthLowerDownLeft, "MouthLowerDownRight": .mouthLowerDownRight,
        "MouthUpperUpLeft": .mouthUpperUpLeft, "MouthUpperUpRight": .mouthUpperUpRight,
        "BrowDownLeft": .browDownLeft, "BrowDownRight": .browDownRight, "BrowInnerUp": .browInnerUp,
        "BrowOuterUpLeft": .browOuterUpLeft, "BrowOuterUpRight": .browOuterUpRight
    ]

    override init() {
        super.init()
        session.delegate = self
        session.delegateQueue = captureQueue
        sender.onStatus = { [weak self] status in
            if let self, !self.useUSB { self.network = status }
        }
        usbSender.onStatus = { [weak self] status in
            if let self, self.useUSB { self.network = status }
        }
    }

    func start() {
        guard ARFaceTrackingConfiguration.isSupported else {
            tracking = "이 아이폰은 ARKit 얼굴 추적을 지원하지 않습니다"; return
        }
        let destination = host.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = subject.trimmingCharacters(in: .whitespacesAndNewlines)
        let portNumber = UInt16(port) ?? 0
        guard (useUSB || (FaceSender.validIPv4(destination) && portNumber > 0)),
              !name.isEmpty, name.utf8.count <= 128, !name.contains("\0") else {
            tracking = "PC IP·포트·Subject를 확인해 주세요"; return
        }
        wantsRunning = true; requestID += 1
        let request = requestID
        let startIfAllowed: (Bool) -> Void = { [weak self] allowed in
            DispatchQueue.main.async {
                guard let self, self.requestID == request, self.wantsRunning, self.foreground else { return }
                guard allowed else {
                    self.wantsRunning = false
                    self.tracking = "아이폰 설정에서 카메라 접근을 허용해 주세요"; return
                }
                self.host = destination; self.subject = name
                UserDefaults.standard.set(destination, forKey: "pcIP")
                UserDefaults.standard.set(self.port, forKey: "pcPort")
                UserDefaults.standard.set(name, forKey: "subject")
                UserDefaults.standard.set(self.useUSB, forKey: "useUSB")
                self.running = true; self.tracking = "얼굴을 카메라 정면에 보여주세요"
                UIApplication.shared.isIdleTimerDisabled = true
                if self.useUSB { self.usbSender.start(subject: name, fps: self.fps) }
                else { self.sender.start(address: destination, port: portNumber, subject: name, fps: self.fps) }
                let captureFPS = self.fps
                let selectedSlot = self.useUSB ? self.usbSender.latest : self.sender.latest
                self.captureQueue.async {
                    self.frameSlot = selectedSlot
                    self.firstTimestamp = nil; self.lastUI = 0; self.captureEnabled = true
                    self.session.delegate = self
                    self.session.delegateQueue = self.captureQueue
                    let config = ARFaceTrackingConfiguration()
                    config.maximumNumberOfTrackedFaces = 1
                    config.isLightEstimationEnabled = false
                    let formats = ARFaceTrackingConfiguration.supportedVideoFormats.filter { $0.framesPerSecond >= captureFPS }
                    if let format = formats.min(by: {
                        if $0.framesPerSecond != $1.framesPerSecond { return $0.framesPerSecond < $1.framesPerSecond }
                        return $0.imageResolution.width * $0.imageResolution.height < $1.imageResolution.width * $1.imageResolution.height
                    }) { config.videoFormat = format }
                    self.session.run(config, options: [.resetTracking, .removeExistingAnchors])
                }
            }
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: startIfAllowed(true)
        case .notDetermined: AVCaptureDevice.requestAccess(for: .video, completionHandler: startIfAllowed)
        default: startIfAllowed(false)
        }
    }

    func stop() { wantsRunning = false; suspend() }

    private func suspend() {
        requestID += 1; running = false; values = [0, 0, 0]
        UIApplication.shared.isIdleTimerDisabled = false
        sender.stop()
        usbSender.stop()
        captureQueue.async {
            self.captureEnabled = false
            self.session.pause()
            self.frameSlot.clear()
        }
        tracking = "전송 일시 정지"
    }

    func setForeground(_ active: Bool) {
        foreground = active
        if active { if wantsRunning && !running { start() } }
        else { suspend() }
    }

    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        guard captureEnabled else { return }
        let now = CACurrentMediaTime()
        // Compare ARKit timestamps to ARKit timestamps, not to another clock epoch.
        if let newest = session.currentFrame, newest.timestamp - frame.timestamp > 0.15 { return }
        guard let face = frame.anchors.compactMap({ $0 as? ARFaceAnchor }).first, face.isTracked else {
            frameSlot.clear()
            updateUI(now: now, text: "얼굴을 찾지 못했어요 · 정면을 비춰주세요", values: [0, 0, 0])
            return
        }
        if firstTimestamp == nil { firstTimestamp = frame.timestamp }
        let left = face.blendShapes[.eyeBlinkLeft]?.floatValue ?? 0
        let right = face.blendShapes[.eyeBlinkRight]?.floatValue ?? 0
        let mouth = face.blendShapes[.jawOpen]?.floatValue ?? 0
        let curves = Self.channels.mapValues { face.blendShapes[$0]?.floatValue ?? 0 }
        frameSlot.replace(with: FaceFrame(capturedAt: now,
            elapsed: max(0, frame.timestamp - (firstTimestamp ?? frame.timestamp)), curves: curves))
        updateUI(now: now, text: "얼굴 인식 중", values: [left, right, mouth])
    }

    private func updateUI(now: TimeInterval, text: String, values: [Float]) {
        guard now - lastUI >= 0.1 else { return }
        lastUI = now
        DispatchQueue.main.async { [weak self] in
            guard let self, self.running else { return }
            self.tracking = text; self.values = values
        }
    }

    func sessionWasInterrupted(_ session: ARSession) {
        frameSlot.clear()
        DispatchQueue.main.async { [weak self] in self?.tracking = "카메라가 다른 작업으로 중단됐습니다" }
    }
    func sessionInterruptionEnded(_ session: ARSession) {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.wantsRunning, self.foreground else { return }
            self.start()
        }
    }
    func session(_ session: ARSession, didFailWithError error: Error) {
        frameSlot.clear()
        DispatchQueue.main.async { [weak self] in
            self?.stop(); self?.tracking = "카메라 오류: \(error.localizedDescription)"
        }
    }
}
