import SwiftUI
import Combine

struct WaterLockBarView: View {
    let onUnlock: () -> Void

    private let holdDuration: TimeInterval = 1.5
    @State private var isPressing = false
    @State private var pressStartDate: Date?
    @State private var progress: Double = 0

    private let frameTimer = Timer.publish(every: 1.0 / 60.0, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(AppTheme.card2)

                HStack(spacing: 0) {
                    Rectangle()
                        .fill(AppTheme.amber.opacity(0.32))
                        .frame(width: geo.size.width * progress)
                    Spacer(minLength: 0)
                }
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                Text(
                    isPressing
                    ? "🔓 持續按住解鎖 (\(String(format: "%.1f", max(0, holdDuration * (1 - progress))))s)..."
                    : "🔓 長按 1.5 秒解鎖螢幕"
                )
                .font(.system(size: 14, weight: .heavy))
                .monospacedDigit()
                .foregroundStyle(AppTheme.amberBright)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(AppTheme.amber, lineWidth: 1.5)
            )
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !isPressing {
                            isPressing = true
                            pressStartDate = Date()
                            progress = 0
                        }
                    }
                    .onEnded { _ in
                        cancelHold()
                    }
            )
        }
        .frame(height: 50)
        .onReceive(frameTimer) { now in
            guard isPressing, let start = pressStartDate else { return }
            let elapsed = now.timeIntervalSince(start)
            let pct = min(1.0, elapsed / holdDuration)
            progress = pct
            if pct >= 1.0 {
                isPressing = false
                pressStartDate = nil
                progress = 0
                onUnlock()
            }
        }
        .onDisappear {
            cancelHold()
        }
    }

    private func cancelHold() {
        isPressing = false
        pressStartDate = nil
        withAnimation(.easeOut(duration: 0.15)) {
            progress = 0
        }
    }
}
