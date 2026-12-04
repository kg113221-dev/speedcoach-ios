import SwiftUI

struct ReportChartsPage: View {
    let record: WorkoutRecord

    @State private var showSpmOverlay: Bool = true
    @State private var zoomLevel: Double = 1.0
    @State private var panOffset: Double = 0.0

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Button {
                    showSpmOverlay.toggle()
                } label: {
                    Text(showSpmOverlay ? "📈 疊加划槳率 (SPM): 開" : "📈 疊加划槳率 (SPM): 關")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(showSpmOverlay ? AppTheme.accent : AppTheme.muted)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(showSpmOverlay ? AppTheme.accent.opacity(0.10) : AppTheme.card2)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule().stroke(showSpmOverlay ? AppTheme.accent.opacity(0.5) : AppTheme.border, lineWidth: 1)
                        )
                }

                Spacer()

                if zoomLevel > 1.01 {
                    Text(String(format: "%.1fx", zoomLevel))
                        .font(.system(size: 11, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.accent)
                }

                Button {
                    withAnimation(.easeOut(duration: 0.2)) {
                        zoomLevel = 1.0
                        panOffset = 0.0
                    }
                } label: {
                    Text("重置縮放")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(AppTheme.text)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(AppTheme.card2)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(AppTheme.border, lineWidth: 1))
                }
            }

            ZoomableTelemetryChart(
                title: "速度 vs 時間 (雙指捏合放大 / 拖曳平移)",
                samples: record.samples,
                xAxisMode: .time,
                showSpmOverlay: showSpmOverlay,
                zoomLevel: $zoomLevel,
                panOffset: $panOffset
            )

            ZoomableTelemetryChart(
                title: "速度 vs 距離 (雙指捏合放大 / 拖曳平移)",
                samples: record.samples,
                xAxisMode: .distance,
                showSpmOverlay: showSpmOverlay,
                zoomLevel: $zoomLevel,
                panOffset: $panOffset
            )
        }
    }
}

private struct ZoomableTelemetryChart: View {
    enum XAxisMode {
        case time
        case distance
    }

    let title: String
    let samples: [WorkoutSample]
    let xAxisMode: XAxisMode
    let showSpmOverlay: Bool
    @Binding var zoomLevel: Double
    @Binding var panOffset: Double

    @State private var baseZoom: Double = 1.0
    @State private var isPinching: Bool = false
    @State private var basePan: Double = 0.0
    @State private var isDragging: Bool = false

    private func xValue(of sample: WorkoutSample) -> Double {
        switch xAxisMode {
        case .time: return Double(sample.timeSec)
        case .distance: return sample.distanceM
        }
    }

    private func xLabel(_ value: Double) -> String {
        switch xAxisMode {
        case .time: return FormatUtils.fmtTime(Int(value))
        case .distance: return "\(Int(value.rounded()))m"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(AppTheme.accent)
                Spacer()
                HStack(spacing: 8) {
                    legendDot(color: AppTheme.accent, label: "速度")
                    if showSpmOverlay {
                        legendDot(color: AppTheme.amber, label: "SPM")
                    }
                }
            }

            Canvas { context, size in
                let rect = CGRect(origin: .zero, size: size)
                context.fill(Path(rect), with: .color(AppTheme.chartBg))

                guard samples.count >= 2 else {
                    let msg = Text("尚無足夠訓練曲線數據")
                        .font(.system(size: 12))
                        .foregroundStyle(AppTheme.muted)
                    context.draw(msg, at: CGPoint(x: size.width / 2, y: size.height / 2), anchor: .center)
                    return
                }

                let totalPts = samples.count
                let viewCount = max(2, Int(floor(Double(totalPts) / zoomLevel)))
                let maxStart = max(0, totalPts - viewCount)
                let startIdx = min(maxStart, max(0, Int(floor(panOffset * Double(maxStart)))))
                let slice = Array(samples[startIdx ..< min(totalPts, startIdx + viewCount)])
                guard slice.count >= 2 else { return }

                let padL: CGFloat = 38
                let padR: CGFloat = 38
                let padT: CGFloat = 18
                let padB: CGFloat = 24
                let w = max(1, size.width - padL - padR)
                let h = max(1, size.height - padT - padB)

                let minX = xValue(of: slice[0])
                let maxX = max(minX + 1.0, xValue(of: slice[slice.count - 1]))
                let maxSpd = max(12.0, slice.map(\.speedKmh).max() ?? 12.0)
                let maxSpm = 100.0

                // Horizontal grid lines
                for g in 0...4 {
                    let y = padT + (h * CGFloat(g)) / 4.0
                    var gridPath = Path()
                    gridPath.move(to: CGPoint(x: padL, y: y))
                    gridPath.addLine(to: CGPoint(x: padL + w, y: y))
                    context.stroke(gridPath, with: .color(AppTheme.gridLine), lineWidth: 1)
                }

                // Speed curve (Cyan) + subtle area fill
                var speedPath = Path()
                var areaPath = Path()
                for (idx, s) in slice.enumerated() {
                    let x = padL + CGFloat((xValue(of: s) - minX) / (maxX - minX)) * w
                    let y = padT + h - CGFloat(s.speedKmh / maxSpd) * h
                    let pt = CGPoint(x: x, y: y)
                    if idx == 0 {
                        speedPath.move(to: pt)
                        areaPath.move(to: CGPoint(x: x, y: padT + h))
                        areaPath.addLine(to: pt)
                    } else {
                        speedPath.addLine(to: pt)
                        areaPath.addLine(to: pt)
                    }
                    if idx == slice.count - 1 {
                        areaPath.addLine(to: CGPoint(x: x, y: padT + h))
                        areaPath.closeSubpath()
                    }
                }
                context.fill(
                    areaPath,
                    with: .linearGradient(
                        Gradient(colors: [AppTheme.accent.opacity(0.20), AppTheme.accent.opacity(0.01)]),
                        startPoint: CGPoint(x: 0, y: padT),
                        endPoint: CGPoint(x: 0, y: padT + h)
                    )
                )
                context.stroke(
                    speedPath,
                    with: .color(AppTheme.accent),
                    style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
                )

                // SPM Overlay (Amber)
                if showSpmOverlay {
                    var spmPath = Path()
                    for (idx, s) in slice.enumerated() {
                        let x = padL + CGFloat((xValue(of: s) - minX) / (maxX - minX)) * w
                        let clampedSpm = min(maxSpm, Double(s.spm))
                        let y = padT + h - CGFloat(clampedSpm / maxSpm) * h
                        let pt = CGPoint(x: x, y: y)
                        if idx == 0 {
                            spmPath.move(to: pt)
                        } else {
                            spmPath.addLine(to: pt)
                        }
                    }
                    context.stroke(
                        spmPath,
                        with: .color(AppTheme.amber),
                        style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round)
                    )
                }

                // Axis Labels
                let spdTop = Text(String(format: "%.0fkm/h", maxSpd))
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(AppTheme.accent)
                context.draw(spdTop, at: CGPoint(x: 4, y: padT + 4), anchor: .leading)

                let spdMid = Text(String(format: "%.0f", maxSpd / 2.0))
                    .font(.system(size: 9))
                    .foregroundStyle(AppTheme.muted)
                context.draw(spdMid, at: CGPoint(x: 4, y: padT + h / 2.0), anchor: .leading)

                if showSpmOverlay {
                    let spmTop = Text("100spm")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(AppTheme.amber)
                    context.draw(spmTop, at: CGPoint(x: size.width - 4, y: padT + 4), anchor: .trailing)
                }

                let startLbl = Text(xLabel(minX))
                    .font(.system(size: 10))
                    .foregroundStyle(AppTheme.muted)
                context.draw(startLbl, at: CGPoint(x: padL, y: size.height - 8), anchor: .leading)

                let endLbl = Text(xLabel(maxX))
                    .font(.system(size: 10))
                    .foregroundStyle(AppTheme.muted)
                context.draw(endLbl, at: CGPoint(x: padL + w, y: size.height - 8), anchor: .trailing)
            }
            .frame(height: 215)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .gesture(
                MagnifyGesture()
                    .onChanged { value in
                        if !isPinching {
                            isPinching = true
                            baseZoom = zoomLevel
                        }
                        zoomLevel = min(12.0, max(1.0, baseZoom * Double(value.magnification)))
                    }
                    .onEnded { _ in
                        isPinching = false
                    }
            )
            .simultaneousGesture(
                DragGesture()
                    .onChanged { value in
                        guard zoomLevel > 1.0 else { return }
                        if !isDragging {
                            isDragging = true
                            basePan = panOffset
                        }
                        let dx = Double(value.translation.width)
                        panOffset = min(1.0, max(0.0, basePan - dx / 220.0))
                    }
                    .onEnded { _ in
                        isDragging = false
                    }
            )
        }
        .tacticalCard(cornerRadius: 12, padding: 10)
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(AppTheme.muted)
        }
    }
}
