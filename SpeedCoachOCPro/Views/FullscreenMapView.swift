import SwiftUI
import MapKit

struct FullscreenMapView: View {
    @Environment(\.dismiss) private var dismiss
    let record: WorkoutRecord

    enum MapLayerOption: String, CaseIterable, Identifiable {
        case hybrid = "混合"
        case imagery = "衛星"
        case standard = "標準"

        var id: String { rawValue }

        var mapStyle: MapStyle {
            switch self {
            case .hybrid: return .hybrid(elevation: .flat)
            case .imagery: return .imagery(elevation: .flat)
            case .standard: return .standard(elevation: .flat)
            }
        }
    }

    @State private var selectedLayer: MapLayerOption = .hybrid
    @State private var cameraPosition: MapCameraPosition = .automatic

    private var workPoints: [TrackPoint] {
        record.workTrackPoints
    }

    var body: some View {
        VStack(spacing: 0) {
            // Modal Top Header
            HStack {
                Text("🗺️ 訓練路線圖 (紅線為有效軌跡)")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(AppTheme.accent)
                    .lineLimit(1)

                Spacer()

                Button {
                    dismiss()
                } label: {
                    Text("✕ 關閉")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(AppTheme.text)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(AppTheme.card2)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(AppTheme.border, lineWidth: 1))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(AppTheme.card)
            .overlay(alignment: .bottom) {
                Rectangle().fill(AppTheme.border).frame(height: 1)
            }

            // Fullscreen Interactive MapKit View
            ZStack(alignment: .topTrailing) {
                Map(position: $cameraPosition) {
                    ForEach(record.workTrackSegments) { segment in
                        MapPolyline(coordinates: segment.coordinates)
                            .stroke(
                                AppTheme.red,
                                style: StrokeStyle(lineWidth: 4.5, lineCap: .round, lineJoin: .round)
                            )
                    }
                    if let first = workPoints.first {
                        Annotation("起點", coordinate: first.coordinate) {
                            ZStack {
                                Circle()
                                    .fill(AppTheme.green)
                                    .frame(width: 14, height: 14)
                                Circle()
                                    .stroke(.white, lineWidth: 2)
                                    .frame(width: 14, height: 14)
                            }
                        }
                    }
                    if let last = workPoints.last {
                        Annotation("終點", coordinate: last.coordinate) {
                            ZStack {
                                Circle()
                                    .fill(AppTheme.red)
                                    .frame(width: 14, height: 14)
                                Circle()
                                    .stroke(.white, lineWidth: 2)
                                    .frame(width: 14, height: 14)
                            }
                        }
                    }
                }
                .mapStyle(selectedLayer.mapStyle)
                .mapControls {
                    MapCompass()
                    MapScaleView()
                }

                // Map Layer & Recenter Controls
                VStack(alignment: .trailing, spacing: 8) {
                    Picker("圖層", selection: $selectedLayer) {
                        ForEach(MapLayerOption.allCases) { opt in
                            Text(opt.rawValue).tag(opt)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 180)
                    .background(AppTheme.bg.opacity(0.85))
                    .clipShape(RoundedRectangle(cornerRadius: 8))

                    Button {
                        withAnimation {
                            cameraPosition = .region(TrackMapHelper.boundingRegion(for: workPoints))
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "scope")
                            Text("置中航跡")
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(AppTheme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(AppTheme.bg.opacity(0.88))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(AppTheme.border, lineWidth: 1))
                    }
                }
                .padding(12)
            }

            // Bottom Track Summary Strip
            HStack {
                statMini("有效距離", "\(Int(record.totalDistanceM.rounded())) m")
                Divider().frame(height: 24).background(AppTheme.border)
                statMini("有效時間", FormatUtils.fmtTime(record.workElapsedSec))
                Divider().frame(height: 24).background(AppTheme.border)
                statMini("平均配速", record.avgPace)
                Divider().frame(height: 24).background(AppTheme.border)
                statMini("GPS 點數", "\(workPoints.count)")
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 10)
            .background(AppTheme.card)
            .overlay(alignment: .top) {
                Rectangle().fill(AppTheme.border).frame(height: 1)
            }
        }
        .background(AppTheme.bg)
        .onAppear {
            cameraPosition = .region(TrackMapHelper.boundingRegion(for: workPoints))
        }
    }

    private func statMini(_ title: String, _ val: String) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(AppTheme.muted)
            Text(val)
                .font(.system(size: 13, weight: .heavy))
                .monospacedDigit()
                .foregroundStyle(AppTheme.text)
        }
        .frame(maxWidth: .infinity)
    }
}
