import Foundation

/// UE 5.7 ARKit UDP protocol v6. Only coefficients used by Beuri are populated.
public enum LiveLinkPacket {
    public static let coefficientCount = 61
    // Two inner-brow morphs share BrowInnerUp: 31 inputs drive 32 Beuri morphs.
    public static let activeIndices: [String: Int] = [
        "EyeBlinkLeft": 0, "EyeSquintLeft": 5, "EyeBlinkRight": 7, "EyeSquintRight": 12,
        "JawLeft": 15, "JawRight": 16, "JawOpen": 17,
        "MouthClose": 18, "MouthFunnel": 19, "MouthPucker": 20,
        "MouthLeft": 21, "MouthRight": 22, "MouthSmileLeft": 23, "MouthSmileRight": 24,
        "MouthDimpleLeft": 27, "MouthDimpleRight": 28,
        "MouthStretchLeft": 29, "MouthStretchRight": 30,
        "MouthRollLower": 31, "MouthRollUpper": 32,
        "MouthShrugLower": 33, "MouthShrugUpper": 34,
        "MouthLowerDownLeft": 37, "MouthLowerDownRight": 38,
        "MouthUpperUpLeft": 39, "MouthUpperUpRight": 40,
        "BrowDownLeft": 41, "BrowDownRight": 42, "BrowInnerUp": 43,
        "BrowOuterUpLeft": 44, "BrowOuterUpRight": 45
    ]
    public enum PacketError: Error { case invalidName, invalidTime }

    public static func encode(device: String, subject: String, seconds: Double,
                              curves: [String: Float]) throws -> Data {
        guard seconds.isFinite, seconds >= 0 else { throw PacketError.invalidTime }
        var result = Data([6])
        for name in [device, subject] {
            let bytes = Data(name.utf8)
            guard !bytes.isEmpty, bytes.count <= 128, !bytes.contains(0) else { throw PacketError.invalidName }
            append(UInt32(bytes.count), to: &result)
            result.append(bytes)
        }
        let frame = seconds * 60
        guard frame.isFinite else { throw PacketError.invalidTime }
        append(UInt32(frame.rounded(.down).truncatingRemainder(dividingBy: Double(Int32.max))), to: &result)
        append(Float(frame - frame.rounded(.down)).bitPattern, to: &result)
        append(60, to: &result)
        append(1, to: &result)
        result.append(UInt8(coefficientCount))
        var coefficients = [Float](repeating: 0, count: coefficientCount)
        for (name, index) in activeIndices { coefficients[index] = sanitize(curves[name] ?? 0) }
        for value in coefficients {
            append(value.bitPattern, to: &result)
        }
        return result
    }

    private static func sanitize(_ value: Float) -> Float {
        value.isFinite ? min(1, max(0, value)) : 0
    }
    private static func append(_ value: UInt32, to data: inout Data) {
        data.append(UInt8((value >> 24) & 255))
        data.append(UInt8((value >> 16) & 255))
        data.append(UInt8((value >> 8) & 255))
        data.append(UInt8(value & 255))
    }
}

public struct FaceFrame {
    public let capturedAt: TimeInterval
    public let elapsed: TimeInterval
    public let curves: [String: Float]
    public init(capturedAt: TimeInterval, elapsed: TimeInterval, curves: [String: Float]) {
        self.capturedAt = capturedAt; self.elapsed = elapsed
        self.curves = curves
    }
}

/// There is never a growing queue of facial poses.
public final class LatestFaceFrame {
    private let lock = NSLock()
    private var pending: FaceFrame?
    public init() {}
    public func replace(with frame: FaceFrame) {
        lock.lock(); defer { lock.unlock() }; pending = frame
    }
    public func take(now: TimeInterval, maxAge: TimeInterval = 0.15) -> FaceFrame? {
        lock.lock(); defer { lock.unlock() }
        let frame = pending; pending = nil
        guard let frame, now >= frame.capturedAt, now - frame.capturedAt <= maxAge else { return nil }
        return frame
    }
    public func clear() {
        lock.lock(); defer { lock.unlock() }; pending = nil
    }
}
