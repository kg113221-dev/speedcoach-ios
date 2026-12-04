import Foundation
import CoreMotion

final class MotionSPMEngine {
    struct MeterSnapshot {
        let hpHoriz: Double
        let currentSpm: Int
        let isActive: Bool
        let statusText: String
    }

    private let motionManager = CMMotionManager()
    private let motionQueue: OperationQueue = {
        let q = OperationQueue()
        q.name = "com.speedcoach.ocpro.motion"
        q.maxConcurrentOperationCount = 1
        q.qualityOfService = .userInteractive
        return q
    }()

    /// Standard gravity constant used to convert iOS CoreMotion G-units into m/s²
    private let gToMps2: Double = 9.80665

    private let stateLock = NSLock()
    private var tier: SensitivityTier = .med

    // Gravity isolation & single-peak hysteresis state (accessed on motionQueue)
    private var hasSeededGravity = false
    private var gravX: Double = 0
    private var gravY: Double = 0
    private var gravZ: Double = -9.80665
    private var hpHoriz: Double = 0
    private var peakArmed = true
    private var cyclePeak: Double = 0
    private var lastStrokeTsMs: Double = 0
    private var strokeIntervalsMs: [Double] = []
    private var currentSpm: Int = 0
    private var lastUiEmitMs: Double = 0
    private var sensorActive = false

    var onMeterUpdate: ((MeterSnapshot) -> Void)?
    var onStrokeDetected: ((Int) -> Void)?

    func setTier(_ newTier: SensitivityTier) {
        stateLock.lock()
        tier = newTier
        stateLock.unlock()
    }

    func start() {
        guard motionManager.isAccelerometerAvailable else {
            DispatchQueue.main.async { [weak self] in
                self?.onMeterUpdate?(
                    MeterSnapshot(
                        hpHoriz: 0,
                        currentSpm: 0,
                        isActive: false,
                        statusText: "動感: 無感測器"
                    )
                )
            }
            return
        }

        if motionManager.isAccelerometerActive { return }

        motionManager.accelerometerUpdateInterval = 1.0 / 60.0
        motionManager.startAccelerometerUpdates(to: motionQueue) { [weak self] data, _ in
            guard let self, let data else { return }
            self.processAccelerometer(data)
        }
    }

    func stop() {
        if motionManager.isAccelerometerActive {
            motionManager.stopAccelerometerUpdates()
        }
    }

    func resetSessionState() {
        motionQueue.addOperation { [weak self] in
            guard let self else { return }
            self.hpHoriz = 0
            self.peakArmed = true
            self.cyclePeak = 0
            self.lastStrokeTsMs = 0
            self.strokeIntervalsMs.removeAll()
            self.currentSpm = 0
        }
    }

    private func processAccelerometer(_ data: CMAccelerometerData) {
        stateLock.lock()
        let activeTier = tier
        stateLock.unlock()

        // CoreMotion accelerometer returns G; convert to m/s² to match Web DeviceMotion scale
        let ax = data.acceleration.x * gToMps2
        let ay = data.acceleration.y * gToMps2
        let az = data.acceleration.z * gToMps2

        if !hasSeededGravity {
            gravX = ax
            gravY = ay
            gravZ = az
            hasSeededGravity = true
        }

        // Low-pass gravity isolation (alpha = 0.10)
        gravX = 0.90 * gravX + 0.10 * ax
        gravY = 0.90 * gravY + 0.10 * ay
        gravZ = 0.90 * gravZ + 0.10 * az

        let linX = ax - gravX
        let linY = ay - gravY
        let horizMag = hypot(linX, linY)

        // Band-pass smoothing
        hpHoriz = hpHoriz + activeTier.alpha * (horizMag - hpHoriz)
        if hpHoriz > cyclePeak { cyclePeak = hpHoriz }

        let nowMs = ProcessInfo.processInfo.systemUptime * 1000.0
        var strokeTriggered = false

        // Single-peak hysteresis: must drop below 0.45 * thresh before re-arming
        if !peakArmed && hpHoriz < activeTier.thresh * 0.45 {
            peakArmed = true
        }

        if peakArmed && hpHoriz >= activeTier.thresh && (nowMs - lastStrokeTsMs) >= activeTier.refractoryMs {
            peakArmed = false
            if lastStrokeTsMs > 0 {
                let dt = nowMs - lastStrokeTsMs
                if dt >= 480 && dt <= 2400 {
                    strokeIntervalsMs.append(dt)
                    if strokeIntervalsMs.count > 4 {
                        strokeIntervalsMs.removeFirst()
                    }
                    let avgDt = strokeIntervalsMs.reduce(0, +) / Double(strokeIntervalsMs.count)
                    currentSpm = Int((60_000.0 / avgDt).rounded())
                }
            }
            lastStrokeTsMs = nowMs
            cyclePeak = 0
            strokeTriggered = true
        }

        if lastStrokeTsMs > 0 && (nowMs - lastStrokeTsMs) > 2800 {
            if currentSpm != 0 {
                currentSpm = 0
                strokeIntervalsMs.removeAll()
            }
        }

        let becameActive = !sensorActive
        sensorActive = true

        if strokeTriggered {
            let spmValue = currentSpm
            DispatchQueue.main.async { [weak self] in
                self?.onStrokeDetected?(spmValue)
            }
        }

        // Throttle oscilloscope UI updates to ~25 Hz (every 40ms) or immediate on stroke/activation
        if becameActive || strokeTriggered || (nowMs - lastUiEmitMs) >= 40 {
            lastUiEmitMs = nowMs
            let snapshot = MeterSnapshot(
                hpHoriz: hpHoriz,
                currentSpm: currentSpm,
                isActive: true,
                statusText: "動感: 運作中"
            )
            DispatchQueue.main.async { [weak self] in
                self?.onMeterUpdate?(snapshot)
            }
        }
    }
}
