import Foundation
import SwiftUI
import UIKit

enum ActiveScreen {
    case hud
    case report
    case history
}

@MainActor
final class WorkoutViewModel: ObservableObject {
    // MARK: - Navigation & History
    @Published var activeScreen: ActiveScreen = .hud
    @Published var historyRecords: [WorkoutRecord] = []
    @Published var selectedReportRecord: WorkoutRecord = .empty

    // MARK: - Sensor & GPS Status
    @Published var gpsStatusText: String = "GPS: 等待定位"
    @Published var gpsReady: Bool = false
    @Published var sensorStatusText: String = "動感: 點擊啟動"
    @Published var sensorActive: Bool = false
    @Published var sensitivityTier: SensitivityTier

    // MARK: - Mode & Interval Config
    @Published var mode: WorkoutMode = .free
    @Published var intervalSets: Int = 4
    @Published var intervalTargetDist: Int = 200
    @Published var intervalRestSec: Int = 60

    // MARK: - Live Workout State
    @Published var isRunning: Bool = false
    @Published var isCountingDown: Bool = false
    @Published var countdownValue: Int = 5
    @Published var ivPhase: IntervalPhase = .work
    @Published var ivCurrentSet: Int = 1
    @Published var ivRestRemaining: Int = 0

    @Published var workElapsedSec: Int = 0
    @Published var totalDistanceM: Double = 0
    @Published var totalStrokes: Int = 0
    @Published var maxSpeedKmh: Double = 0
    @Published var smoothedSpeedKmh: Double = 0
    @Published var currentSpm: Int = 0
    @Published var hpHoriz: Double = 0

    // MARK: - Metronome & Lock & Toast
    @Published var metroOn: Bool = false
    @Published var metroBpm: Int = 45
    @Published var beatFlash: Bool = false
    @Published var isWaterLocked: Bool = false
    @Published var splitToast: SplitToastData?

    // MARK: - Private Engines & Session Counters
    private let motionEngine = MotionSPMEngine()
    private let gpsEngine = LocationGPSEngine()
    private let audioEngine = AudioMetronomeEngine()
    private let store = WorkoutStore()

    private var tickTimer: Timer?
    private var countdownTimer: Timer?
    private var toastDismissTask: Task<Void, Never>?

    private var ivSetStartDist: Double = 0
    private var ivSetStartTime: Int = 0
    private var ivSetStartStrokes: Int = 0
    private var next500Mark: Double = 500
    private var last500Time: Int = 0
    private var last500Strokes: Int = 0

    private var currentSamples: [WorkoutSample] = []
    private var currentTrackPoints: [TrackPoint] = []
    private var currentSprintRecords: [SprintRecord] = []
    private var sessionDate: Date = Date()

    private static let sensKey = "sc_sens_idx"

    init() {
        let savedIdx = UserDefaults.standard.object(forKey: Self.sensKey) as? Int ?? SensitivityTier.med.rawValue
        let initialTier = SensitivityTier(rawValue: savedIdx) ?? .med
        self.sensitivityTier = initialTier

        self.historyRecords = store.loadAll()
        if let latest = historyRecords.first {
            self.selectedReportRecord = latest
        }

        motionEngine.setTier(initialTier)
        bindEngines()
        motionEngine.start()
    }

    private func bindEngines() {
        motionEngine.onMeterUpdate = { [weak self] snapshot in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.hpHoriz = snapshot.hpHoriz
                self.currentSpm = snapshot.currentSpm
                self.sensorActive = snapshot.isActive
                self.sensorStatusText = snapshot.statusText
            }
        }

        motionEngine.onStrokeDetected = { [weak self] spm in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.currentSpm = spm
                if self.isRunning && (self.mode == .free || self.ivPhase == .work) {
                    self.totalStrokes += 1
                }
            }
        }

        gpsEngine.onStatusChange = { [weak self] text, isOk in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.gpsStatusText = text
                self.gpsReady = isOk
            }
        }

        gpsEngine.onUpdate = { [weak self] update in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.handleGPSUpdate(update)
            }
        }

        audioEngine.onMetronomeBeat = { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.beatFlash = true
                try? await Task.sleep(nanoseconds: 90_000_000)
                self.beatFlash = false
            }
        }
    }

    // MARK: - Computed HUD Strings

    var paceText: String {
        FormatUtils.speedToPace(smoothedSpeedKmh)
    }

    var dpsText: String {
        guard totalStrokes > 0 else { return "0.0" }
        return String(format: "%.2f", totalDistanceM / Double(totalStrokes))
    }

    var intervalRemainingM: Int {
        max(0, Int((Double(intervalTargetDist) - (totalDistanceM - ivSetStartDist)).rounded()))
    }

    var intervalBannerText: String {
        if ivPhase == .work {
            return "第 \(ivCurrentSet) / \(intervalSets) 組 · 衝刺 (WORK) · 剩餘 \(intervalRemainingM)m"
        } else {
            return "組間休息 (REST) \(ivRestRemaining)s · 此階段不計距離"
        }
    }

    var spmBarFillFraction: Double {
        min(1.0, max(0.0, hpHoriz / sensitivityTier.maxBar))
    }

    var spmBarTriggered: Bool {
        hpHoriz >= sensitivityTier.thresh
    }

    // MARK: - Topbar Controls

    func requestGPS() {
        gpsEngine.requestPermissionAndStart()
    }

    func startMotionSensor() {
        motionEngine.start()
    }

    func cycleSensitivity() {
        sensitivityTier = sensitivityTier.next
        UserDefaults.standard.set(sensitivityTier.rawValue, forKey: Self.sensKey)
        motionEngine.setTier(sensitivityTier)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func selectMode(_ newMode: WorkoutMode) {
        guard !isRunning && !isCountingDown else { return }
        mode = newMode
    }

    // MARK: - Metronome Controls

    func toggleMetronome() {
        metroOn.toggle()
        if metroOn {
            audioEngine.startMetronome(bpm: metroBpm)
        } else {
            audioEngine.stopMetronome()
            beatFlash = false
        }
    }

    func adjustMetronome(delta: Int) {
        metroBpm = max(20, min(120, metroBpm + delta))
        if metroOn {
            audioEngine.updateMetronome(bpm: metroBpm)
        }
    }

    // MARK: - Water Lock

    func engageWaterLock() {
        isWaterLocked = true
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    func disengageWaterLock() {
        isWaterLocked = false
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    // MARK: - Workout Lifecycle

    func toggleStartStop() {
        if !isRunning && !isCountingDown {
            startCountdown()
        } else if isRunning {
            stopWorkout()
        }
    }

    func startCountdown() {
        motionEngine.start()
        gpsEngine.requestPermissionAndStart()
        audioEngine.prepareAudioSession()

        // Clamp interval parameters
        intervalSets = max(1, min(50, intervalSets))
        intervalTargetDist = max(20, min(5000, intervalTargetDist))
        intervalRestSec = max(5, min(600, intervalRestSec))

        isCountingDown = true
        countdownValue = 5
        UIApplication.shared.isIdleTimerDisabled = true
        audioEngine.playBeep(frequency: 700, duration: 0.08, gain: 0.25)

        countdownTimer?.invalidate()
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.countdownValue -= 1
                if self.countdownValue > 0 {
                    self.audioEngine.playBeep(frequency: 700, duration: 0.08, gain: 0.25)
                } else {
                    self.countdownTimer?.invalidate()
                    self.countdownTimer = nil
                    self.beginSession()
                }
            }
        }
    }

    func skipCountdown() {
        countdownTimer?.invalidate()
        countdownTimer = nil
        beginSession()
    }

    private func beginSession() {
        isCountingDown = false
        isRunning = true
        UIApplication.shared.isIdleTimerDisabled = true

        sessionDate = Date()
        workElapsedSec = 0
        totalDistanceM = 0
        totalStrokes = 0
        maxSpeedKmh = 0
        next500Mark = 500
        last500Time = 0
        last500Strokes = 0
        currentSamples = []
        currentTrackPoints = []
        currentSprintRecords = []
        motionEngine.resetSessionState()

        if mode == .interval {
            ivCurrentSet = 1
            ivPhase = .work
            ivRestRemaining = 0
            ivSetStartDist = 0
            ivSetStartTime = 0
            ivSetStartStrokes = 0
        }

        audioEngine.playBeep(frequency: 1046, duration: 0.15, gain: 0.30)

        tickTimer?.invalidate()
        tickTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.handleSecondTick()
            }
        }
    }

    private func handleSecondTick() {
        guard isRunning else { return }

        if mode == .free || ivPhase == .work {
            workElapsedSec += 1
            currentSamples.append(
                WorkoutSample(
                    timeSec: workElapsedSec,
                    distanceM: totalDistanceM,
                    speedKmh: smoothedSpeedKmh,
                    spm: currentSpm,
                    totalStrokes: totalStrokes
                )
            )
        } else if mode == .interval && ivPhase == .rest {
            ivRestRemaining -= 1
            if ivRestRemaining <= 0 {
                ivCurrentSet += 1
                ivPhase = .work
                ivSetStartDist = totalDistanceM
                ivSetStartTime = workElapsedSec
                ivSetStartStrokes = totalStrokes
                audioEngine.playBeep(frequency: 1046, duration: 0.15, gain: 0.30)
            }
        }
    }

    private func handleGPSUpdate(_ update: LocationGPSEngine.GPSUpdate) {
        smoothedSpeedKmh = update.smoothedSpeedKmh

        guard isRunning else { return }

        let isWork = (mode == .free || ivPhase == .work)
        currentTrackPoints.append(
            TrackPoint(
                latitude: update.latitude,
                longitude: update.longitude,
                timestamp: update.timestamp,
                phase: isWork ? .work : .rest
            )
        )

        if isWork {
            // Strictly exclude Rest distance & filter GPS spikes
            if update.stepM >= 0.4 && update.stepM <= 25.0 {
                totalDistanceM += update.stepM
            }
            if smoothedSpeedKmh > maxSpeedKmh {
                maxSpeedKmh = smoothedSpeedKmh
            }
            checkMilestones()
        }
    }

    private func checkMilestones() {
        if mode == .free {
            if totalDistanceM >= next500Mark {
                let segSec = max(1, workElapsedSec - last500Time)
                let segStrokes = max(0, totalStrokes - last500Strokes)
                let avgKmh = (500.0 / Double(segSec)) * 3.6
                let avgSpm = Int(((Double(segStrokes) / Double(segSec)) * 60.0).rounded())

                showSplitToast(
                    title: "🏁 完成 \(Int(next500Mark))M 分段",
                    timeStr: FormatUtils.fmtTime(segSec),
                    subtitle: String(format: "均速 %.1f km/h · 均頻 %d SPM", avgKmh, avgSpm)
                )

                last500Time = workElapsedSec
                last500Strokes = totalStrokes
                next500Mark += 500
            }
        } else if mode == .interval && ivPhase == .work {
            let setDistDone = totalDistanceM - ivSetStartDist
            if setDistDone >= Double(intervalTargetDist) {
                let setDur = max(1, workElapsedSec - ivSetStartTime)
                let setStrk = max(0, totalStrokes - ivSetStartStrokes)
                let setKmh = (setDistDone / Double(setDur)) * 3.6
                let setSpm = Int(((Double(setStrk) / Double(setDur)) * 60.0).rounded())

                currentSprintRecords.append(
                    SprintRecord(
                        setNumber: ivCurrentSet,
                        timeSec: setDur,
                        distanceM: Int(setDistDone.rounded()),
                        pace: FormatUtils.speedToPace(setKmh),
                        spm: setSpm
                    )
                )

                audioEngine.playBeep(frequency: 1174, duration: 0.18, gain: 0.35)

                if ivCurrentSet >= intervalSets {
                    stopWorkout()
                } else {
                    ivPhase = .rest
                    ivRestRemaining = intervalRestSec
                }
            }
        }
    }

    private func showSplitToast(title: String, timeStr: String, subtitle: String) {
        splitToast = SplitToastData(title: title, timeStr: timeStr, subtitle: subtitle)
        audioEngine.playBeep(frequency: 1046, duration: 0.14, gain: 0.32)
        toastDismissTask?.cancel()
        toastDismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 5_000_000_000)
            guard !Task.isCancelled else { return }
            self?.splitToast = nil
        }
    }

    func stopWorkout() {
        isRunning = false
        isWaterLocked = false
        tickTimer?.invalidate()
        tickTimer = nil
        UIApplication.shared.isIdleTimerDisabled = false

        // Capture partial sprint if stopped mid-work in interval mode
        if mode == .interval && ivPhase == .work && workElapsedSec > ivSetStartTime {
            let setDur = max(1, workElapsedSec - ivSetStartTime)
            let setDistDone = max(0, totalDistanceM - ivSetStartDist)
            let setStrk = max(0, totalStrokes - ivSetStartStrokes)
            let setKmh = (setDistDone / Double(setDur)) * 3.6
            let setSpm = Int(((Double(setStrk) / Double(setDur)) * 60.0).rounded())

            currentSprintRecords.append(
                SprintRecord(
                    setNumber: ivCurrentSet,
                    timeSec: setDur,
                    distanceM: Int(setDistDone.rounded()),
                    pace: FormatUtils.speedToPace(setKmh),
                    spm: setSpm
                )
            )
        }

        let record = buildCurrentSnapshotRecord()
        selectedReportRecord = record

        if record.workElapsedSec > 0 || record.totalDistanceM >= 1 || record.totalStrokes > 0 {
            historyRecords.insert(record, at: 0)
            store.saveAll(historyRecords)
        }

        activeScreen = .report
    }

    func buildCurrentSnapshotRecord() -> WorkoutRecord {
        WorkoutRecord(
            date: sessionDate,
            mode: mode,
            workElapsedSec: workElapsedSec,
            totalDistanceM: totalDistanceM,
            totalStrokes: totalStrokes,
            maxSpeedKmh: maxSpeedKmh,
            intervalSets: intervalSets,
            intervalTargetDist: intervalTargetDist,
            intervalRestSec: intervalRestSec,
            samples: currentSamples,
            trackPoints: currentTrackPoints,
            sprintRecords: currentSprintRecords
        )
    }

    // MARK: - Navigation & History Actions

    func openCurrentReport() {
        if workElapsedSec > 0 || !currentSamples.isEmpty || !currentTrackPoints.isEmpty {
            selectedReportRecord = buildCurrentSnapshotRecord()
        } else if let latest = historyRecords.first {
            selectedReportRecord = latest
        } else {
            selectedReportRecord = .empty
        }
        activeScreen = .report
    }

    func openHistory() {
        activeScreen = .history
    }

    func openRecordReport(_ record: WorkoutRecord) {
        selectedReportRecord = record
        activeScreen = .report
    }

    func deleteHistory(at offsets: IndexSet) {
        historyRecords.remove(atOffsets: offsets)
        store.saveAll(historyRecords)
    }

    func deleteHistoryRecord(_ record: WorkoutRecord) {
        historyRecords.removeAll { $0.id == record.id }
        store.saveAll(historyRecords)
    }

    func backToHUD() {
        activeScreen = .hud
    }
}
