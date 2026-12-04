import SwiftUI

struct SplitToastView: View {
    let toast: SplitToastData

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(toast.title)
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(AppTheme.accent)
                Spacer()
                Text(toast.timeStr)
                    .font(.system(size: 18, weight: .black))
                    .monospacedDigit()
                    .foregroundStyle(.white)
            }
            Text(toast.subtitle)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.muted)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(hex: 0x0F172A))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(AppTheme.accent, lineWidth: 2)
        )
        .shadow(color: .black.opacity(0.65), radius: 14, y: 6)
    }
}
