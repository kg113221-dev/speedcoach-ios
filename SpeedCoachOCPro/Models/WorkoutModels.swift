import Foundation
import CoreLocation

// MARK: - Sensitivity Tiers (4 Levels, m/s² calibrated)

enum SensitivityTier: Int, CaseIterable, Codable, Identifiable {
    case ultra = 0
    case high = 1
    case med = 2
    case low = 3

    var id: Int { rawValue }

    var key: String {
        switch self {
        case .ultra: return "ultra"
        case .high:  return "high"
        case .med:   return "med"
        case .low:   return "low"
        }
    }

    var label: String {
        switch self {
        case .ultra: return "極高(小龍/平水)"
        case .high:  return "高(標準龍舟)"
        case .med:   return "中(OC/獨木舟)"
        case .low:   return "低(大浪抗干擾)"
        }
    }

    /// Peak threshold in m/s²
    var thresh: Double {
        switch self {
        case .ultra: return 0.22
        case .high:  return 0.45
        case .med:   return 0.85
        case .low:   return 1.45
        }
    }

    /// Band-pass smoothing alpha
    var alpha: Double {
        switch self {
        case .ultra: return 0.28
        case .high:  return 0.25
        case .med:   return 0.22
        case .low:   return 0.18
        }
    }

    /// Minimum refractory interval between strokes (ms)
    var refractoryMs: Double {
        switch self {
        case .ultra: return 520
        case .high:  return 540
        case .med:   return 560
        case .low:   return 600
        }
    }

    /// Oscilloscope bar full-scale value (m/s²)
    var maxBar: Double {
        switch self {
        case .ultra: return 1.2
        case .high:  return 1.8
        case .med:   return 2.5
        case .low:   return 3.5
        }
    }

    var thresholdFraction: Double {
        min(0.92, max(0.08, thresh / maxBar))
    }

    var next: SensitivityTier {
        SensitivityTier(rawValue: (rawValue + 1) % Self.allCases.count) ?? .med
    }
}

// MARK: - Workout Mode & Phases

enum WorkoutMode: String, Codable, CaseIterable, Identifiable {
    case free
    case interval

    var id: String { rawValue }

    var displayTitle: String {
        switch self {
        case .free: return "自由划 (Just Row)"
        case .interval: return "間歇衝刺 (Interval)"
        }
    }

    var shortBadge: String {
        switch self {
        case .free: return "自由划"
        case .interval: return "間歇衝刺"
        }
    }
}

enum IntervalPhase: String, Codable {
    case work
    case rest
}

// MARK: - Telemetry Data Models

struct TrackPoint: Codable, Identifiable, Hashable {
    let id: UUID
    let latitude: Double
    let longitude: Double
    let timestamp: Date
    let phase: IntervalPhase

    init(
        id: UUID = UUID(),
        latitude: Double,
        longitude: Double,
        timestamp: Date = Date(),
        phase: IntervalPhase
    ) {
        self.id = id
        self.latitude = latitude
        self.longitude = longitude
        self.timestamp = timestamp
        self.phase = phase
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct TrackSegment: Identifiable {
    let id: Int
    let coordinates: [CLLocationCoordinate2D]
}

struct WorkoutSample: Codable, Identifiable, Hashable {
    let id: UUID
    let timeSec: Int
    let distanceM: Double
    let speedKmh: Double
    let spm: Int
    let totalStrokes: Int

    init(
        id: UUID = UUID(),
        timeSec: Int,
        distanceM: Double,
        speedKmh: Double,
        spm: Int,
        totalStrokes: Int
    ) {
        self.id = id
        self.timeSec = timeSec
        self.distanceM = distanceM
        self.speedKmh = speedKmh
        self.spm = spm
        self.totalStrokes = totalStrokes
    }
}

struct SprintRecord: Codable, Identifiable, Hashable {
    let id: UUID
    let setNumber: Int
    let timeSec: Int
    let distanceM: Int
    let pace: String
    let spm: Int

    init(
        id: UUID = UUID(),
        setNumber: Int,
        timeSec: Int,
        distanceM: Int,
        pace: String,
        spm: Int
    ) {
        self.id = id
        self.setNumber = setNumber
        self.timeSec = timeSec
        self.distanceM = distanceM
        self.pace = pace
        self.spm = spm
    }
}

struct SplitRow: Identifiable, Hashable {
    let id: Int
    let label: String
    let timeStr: String
    let distanceStr: String
    let paceStr: String
    let spmStr: String
}

struct SplitToastData: Equatable {
    let title: String
    let timeStr: String
    let subtitle: String
}

// MARK: - Saved Workout Record

struct WorkoutRecord: Codable, Identifiable, Hashable {
    let id: UUID
    let date: Date
    let mode: WorkoutMode
    let workElapsedSec: Int
    let totalDistanceM: Double
    let totalStrokes: Int
    let maxSpeedKmh: Double
    let intervalSets: Int
    let intervalTargetDist: Int
    let intervalRestSec: Int
    let samples: [WorkoutSample]
    let trackPoints: [TrackPoint]
    let sprintRecords: [SprintRecord]

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        mode: WorkoutMode,
        workElapsedSec: Int,
        totalDistanceM: Double,
        totalStrokes: Int,
        maxSpeedKmh: Double,
        intervalSets: Int = 4,
        intervalTargetDist: Int = 200,
        intervalRestSec: Int = 60,
        samples: [WorkoutSample],
        trackPoints: [TrackPoint],
        sprintRecords: [SprintRecord]
    ) {
        self.id = id
        self.date = date
        self.mode = mode
        self.workElapsedSec = workElapsedSec
        self.totalDistanceM = totalDistanceM
        self.totalStrokes = totalStrokes
        self.maxSpeedKmh = maxSpeedKmh
        self.intervalSets = intervalSets
        self.intervalTargetDist = intervalTargetDist
        self.intervalRestSec = intervalRestSec
        self.samples = samples
        self.trackPoints = trackPoints
        self.sprintRecords = sprintRecords
    }

    var avgSpeedKmh: Double {
        workElapsedSec > 0 ? (totalDistanceM / Double(workElapsedSec)) * 3.6 : 0.0
    }

    var avgSpm: Int {
        workElapsedSec > 0 ? Int(((Double(totalStrokes) / Double(workElapsedSec)) * 60.0).rounded()) : 0
    }

    var avgDps: Double {
        totalStrokes > 0 ? (totalDistanceM / Double(totalStrokes)) : 0.0
    }

    var avgPace: String {
        FormatUtils.speedToPace(avgSpeedKmh)
    }

    var bestPace: String {
        FormatUtils.speedToPace(maxSpeedKmh)
    }

    var workTrackPoints: [TrackPoint] {
        trackPoints.filter { $0.phase == .work }
    }

    /// Splits work track points into contiguous polylines (separating across rest intervals)
    var workTrackSegments: [TrackSegment] {
        var segments: [TrackSegment] = []
        var current: [CLLocationCoordinate2D] = []
        var segIdx = 0

        for pt in trackPoints {
            if pt.phase == .work {
                current.append(pt.coordinate)
            } else {
                if current.count >= 2 {
                    segments.append(TrackSegment(id: segIdx, coordinates: current))
                    segIdx += 1
                }
                current = []
            }
        }
        if current.count >= 2 {
            segments.append(TrackSegment(id: segIdx, coordinates: current))
        }
        return segments
    }

    func computeFreeSplits(stepM: Int) -> [SplitRow] {
        guard !samples.isEmpty, totalDistanceM >= 10, stepM > 0 else { return [] }
        var rows: [SplitRow] = []
        var nextMark = Double(stepM)
        var prevT = 0
        var prevStrk = 0
        var lapIdx = 1

        for s in samples {
            if s.distanceM >= nextMark {
                let dt = max(1, s.timeSec - prevT)
                let dStrk = max(0, s.totalStrokes - prevStrk)
                let kmh = (Double(stepM) / Double(dt)) * 3.6
                let spm = Int(((Double(dStrk) / Double(dt)) * 60.0).rounded())
                rows.append(
                    SplitRow(
                        id: lapIdx,
                        label: "#\(lapIdx) (\(Int(nextMark))m)",
                        timeStr: FormatUtils.fmtTime(dt),
                        distanceStr: "\(stepM)m",
                        paceStr: FormatUtils.speedToPace(kmh),
                        spmStr: "\(spm)"
                    )
                )
                prevT = s.timeSec
                prevStrk = s.totalStrokes
                nextMark += Double(stepM)
                lapIdx += 1
            }
        }
        return rows
    }

    static let empty = WorkoutRecord(
        mode: .free,
        workElapsedSec: 0,
        totalDistanceM: 0,
        totalStrokes: 0,
        maxSpeedKmh: 0,
        samples: [],
        trackPoints: [],
        sprintRecords: []
    )
}

// MARK: - Formatting & Geo Math Helpers

enum FormatUtils {
    static func fmtTime(_ sec: Int) -> String {
        let clamped = max(0, sec)
        let m = clamped / 60
        let s = clamped % 60
        return String(format: "%02d:%02d", m, s)
    }

    static func speedToPace(_ kmh: Double) -> String {
        guard kmh >= 0.8 else { return "--:--" }
        let secPer500 = 1800.0 / kmh
        guard secPer500 <= 3599 else { return "--:--" }
        return fmtTime(Int(secPer500))
    }

    static func haversineM(lat1: Double, lon1: Double, lat2: Double, lon2: Double) -> Double {
        let earthR = 6_371_000.0
        let toRad = Double.pi / 180.0
        let dLat = (lat2 - lat1) * toRad
        let dLon = (lon2 - lon1) * toRad
        let sinLat = sin(dLat / 2.0)
        let sinLon = sin(dLon / 2.0)
        let a = sinLat * sinLat + cos(lat1 * toRad) * cos(lat2 * toRad) * sinLon * sinLon
        return 2.0 * earthR * atan2(sqrt(a), sqrt(max(0.0, 1.0 - a)))
    }

    static let historyDateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "yyyy/MM/dd HH:mm"
        return df
    }()

    static let fileTimestampFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateFormat = "yyyyMMdd_HHmmss"
        return df
    }()
}
