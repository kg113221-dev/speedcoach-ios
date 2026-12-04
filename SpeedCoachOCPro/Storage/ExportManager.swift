import Foundation

enum ExportManager {
    static func makeCSVFile(for record: WorkoutRecord) -> URL? {
        var lines: [String] = ["time_sec,distance_m,speed_kmh,spm,total_strokes"]
        for s in record.samples {
            lines.append(
                String(
                    format: "%d,%.1f,%.2f,%d,%d",
                    s.timeSec,
                    s.distanceM,
                    s.speedKmh,
                    s.spm,
                    s.totalStrokes
                )
            )
        }
        let csvContent = "\u{FEFF}" + lines.joined(separator: "\n")
        let stamp = FormatUtils.fileTimestampFormatter.string(from: record.date)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("SpeedCoach_\(stamp).csv")
        do {
            try csvContent.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    static func makeGPXFile(for record: WorkoutRecord) -> URL? {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        let stamp = FormatUtils.fileTimestampFormatter.string(from: record.date)
        let trackName = "SpeedCoach OC Pro - \(record.mode.shortBadge) (\(stamp))"

        var xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <gpx version="1.1" creator="SpeedCoach OC Pro iOS" xmlns="http://www.topografix.com/GPX/1/1">
          <metadata>
            <name>\(escapeXML(trackName))</name>
            <time>\(iso.string(from: record.date))</time>
          </metadata>
          <trk>
            <name>\(escapeXML(trackName))</name>
            <type>Paddling</type>
        """

        // Group work points into separate <trkseg> blocks split by rest phases
        var segments: [[TrackPoint]] = []
        var current: [TrackPoint] = []
        for pt in record.trackPoints {
            if pt.phase == .work {
                current.append(pt)
            } else if !current.isEmpty {
                segments.append(current)
                current = []
            }
        }
        if !current.isEmpty {
            segments.append(current)
        }

        for seg in segments {
            xml += "\n    <trkseg>"
            for pt in seg {
                xml += String(
                    format: "\n      <trkpt lat=\"%.7f\" lon=\"%.7f\"><time>%@</time></trkpt>",
                    pt.latitude,
                    pt.longitude,
                    iso.string(from: pt.timestamp)
                )
            }
            xml += "\n    </trkseg>"
        }

        xml += """
        \n  </trk>
        </gpx>
        """

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("SpeedCoach_\(stamp).gpx")
        do {
            try xml.write(to: url, atomically: true, encoding: .utf8)
            return url
        } catch {
            return nil
        }
    }

    private static func escapeXML(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }
}
