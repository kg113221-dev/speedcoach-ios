import SwiftUI

struct CountdownOverlayView: View {
    let count: Int
    let onSkip: () -> Void

    var body: some View {
        ZStack {
            AppTheme.bg.opacity(0.94).ignoresSafeArea()

            VStack(spacing: 16) {
                Text("準備起槳 GET READY")
                    .font(.system(size: 14, weight: .heavy))
                    .tracking(2.0)
                    .foregroundStyle(AppTheme.muted)

                Text("\(count)")
                    .font(.system(size: 116, weight: .black))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.accent)
                    .contentTransition(.numericText())

                Button(action: onSkip) {
                    Text("⚡ 立即開始")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(AppTheme.text)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 11)
                        .background(AppTheme.card2)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(AppTheme.border, lineWidth: 1))
                }
                .padding(.top, 12)
            }
        }
    }
}
