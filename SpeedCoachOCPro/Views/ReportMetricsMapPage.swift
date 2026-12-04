import SwiftUI
import MapKit

enum TrackMapHelper {
    static func boundingRegion(for points: [TrackPoint]) -> MKCoordinateRegion {
        guard !points.isEmpty else {
            return MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 22.391, longitude: 113.972),
                span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
            )
        }

        var minLat = Double.greatestFiniteMagnitude
        var maxLat = -Double.greatestFiniteMagnitude
        var minLon = Double.greatestFiniteMagnitude
        var maxLon = -Double.greatestFiniteMagnitude

        for pt in points {
            minLat = min(minLat, pt.latitude)
            maxLat = max(maxLat, pt.latitude)
            minLon = min(minLon, pt.longitude)
            maxLon = max(maxLon, pt.longitude)
        }

        let center = CLLocationCoordinate2D(
            latitude: (minLat + maxLat) / 2.0,
            longitude: (minLon + maxLon) / 2.0
        )
        let latSpan = max(0.0022, (maxLat - minLat) * 1.4)
        let lonSpan = max(0.0022, (maxLon - minLon) * 1.4)

        return MKCoordinateRegion(
            center: center,
            span: MKCoordinateSpan(latitudeDelta: latSpan, longitudeDelta: lonSpan)
        )
    }
}

struct ReportMetricsMapPage: View {
    let record: WorkoutRecord
    let onExpandMap: () -> Void

    @State private var cameraPosition: MapCameraPosition = .automatic

    private var workPoints: [TrackPoint] {
        record.workTrackPoints
    }

    var body: some View {
        VStack(spacing: 12) {
            // MapKit Red Track Thumbnail
            ZStack(alignment: .bottomTrailing) {
                if workPoints.count >= 2 {
                    Map(position: $cameraPosition, interactionModes: []) {
                        ForEach(record.workTrackSegments) { segment in
                            MapPolyline(coordinates: segment.coordinates)
                                .stroke(
                                    AppTheme.red,
                                    style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
                                )
                        }
                        if let first = workPoints.first {
                            Annotation("", coordinate: first.coordinate) {
                                Circle()
                                    .fill(AppTheme.green)
                                    .frame(width: 10, height: 10)
                                    .overlay(Circle().stroke(.white, lineWidth: 1.5))
                            }
                        }
                        if let last = workPoints.last {
                            Annotation("", coordinate: last.coordinate) {
                                Circle()
                                    .fill(AppTheme.red)
                                    .frame(width: 10, height: 10)
                                    .overlay(Circle().stroke(.white, lineWidth: 1.5))
                            }
                        }
                    }
                    .mapStyle(.hybrid(elevation: .flat))
                    .allowsHitTesting(false)
                } else {
                    ZStack {
                        Color(hex: 0x0B1220)
                        Text("完成戶外 GPS 訓練後將顯示紅色航跡")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(AppTheme.muted)
                    }
                }

                Text("🗺️ 點擊放大互動地圖")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(AppTheme.text)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(AppTheme.bg.opacity(0.85))
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(AppTheme.border, lineWidth: 1))
                    .padding(10)
            }
            .frame(height: 200)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(AppTheme.border, lineWidth: 1)
            )
            .contentShape(Rectangle())
            .onTapGesture {
                onExpandMap()
            }
            .onAppear {
                cameraPosition = .region(TrackMapHelper.boundingRegion(for: workPoints))
            }
            .onChange(of: record.id) { _, _ in
                cameraPosition = .region(TrackMapHelper.boundingRegion(for: workPoints))
            }

            // 9 Detailed Metrics Grid
            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)],
                spacing: 8
            ) {
                metricBox("總計有效時間", FormatUtils.fmtTime(record.workElapsedSec))
                metricBox("總計有效距離", "\(Int(record.totalDistanceM.rounded())) m")
                metricBox("總划水數", "\(record.totalStrokes) 槳")
                metricBox("平均划水頻率", "\(record.avgSpm) SPM")
                metricBox("平均每次划水距離", String(format: "%.2f m", record.avgDps))
                metricBox("平均配速 (/500m)", record.avgPace)
                metricBox("最佳配速 (/500m)", record.bestPace)
                metricBox("平均速度", String(format: "%.1f km/h", record.avgSpeedKmh))
            }

            metricBox("最高速度", String(format: "%.1f km/h", record.maxSpeedKmh))
        }
    }

    private func metricBox(_ key: String, _ val: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(key)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(AppTheme.muted)
            Text(val)
                .font(.system(size: 18, weight: .heavy))
                .monospacedDigit()
                .foregroundStyle(AppTheme.text)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .tacticalCard(cornerRadius: 12, padding: 11)
    }
}
