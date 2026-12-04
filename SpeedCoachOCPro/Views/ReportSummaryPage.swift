import SwiftUI

struct ReportSummaryPage: View {
    let record: WorkoutRecord
    let onExportCSV: () -> Void
    let onExportGPX: () -> Void
    let onOpenHistory: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            // Hero summary card
            VStack(spacing: 6) {
                Text(record.mode == .interval ? "間歇衝刺訓練總結（僅計 WORK 數據）" : "自由划訓練總結")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(AppTheme.muted)

                Text("\(Int(record.totalDistanceM.rounded())) m")
                    .font(.system(size: 48, weight: .black))
                    .monospacedDigit()
                    .foregroundStyle(.white)

                Text("總有效時間 \(FormatUtils.fmtTime(record.workElapsedSec)) · 平均配速 \(record.avgPace) /500m")
                    .font(.system(size: 13, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.accent)

                Text(FormatUtils.historyDateFormatter.string(from: record.date))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(AppTheme.muted)
                    .padding(.top, 2)
            }
            .frame(maxWidth: .infinity)
            .tacticalCard(cornerRadius: 16, padding: 16)

            // Key Averages
            HStack(spacing: 10) {
                summaryBox(
                    label: "平均速度",
                    value: String(format: "%.1f km/h", record.avgSpeedKmh)
                )
                summaryBox(
                    label: "平均槳頻",
                    value: "\(record.avgSpm) SPM"
                )
            }

            HStack(spacing: 10) {
                summaryBox(
                    label: "最高速度",
                    value: String(format: "%.1f km/h", record.maxSpeedKmh)
                )
                summaryBox(
                    label: "總划水數",
                    value: "\(record.totalStrokes) 槳"
                )
            }

            // Export Actions (CSV & GPX)
            HStack(spacing: 10) {
                Button(action: onExportCSV) {
                    Text("📥 匯出 CSV 數據")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(AppTheme.text)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppTheme.card2)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(AppTheme.border, lineWidth: 1)
                        )
                }

                Button(action: onExportGPX) {
                    Text("🗺️ 匯出 GPX 軌跡")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(AppTheme.accent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppTheme.accent.opacity(0.10))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(AppTheme.accent.opacity(0.45), lineWidth: 1)
                        )
                }
            }

            Button(action: onOpenHistory) {
                HStack(spacing: 6) {
                    Image(systemName: "list.bullet.rectangle.portrait")
                    Text("瀏覽本機訓練歷史紀錄")
                }
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(AppTheme.muted)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(AppTheme.card)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(AppTheme.border, lineWidth: 1)
                )
            }
        }
    }

    private func summaryBox(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(AppTheme.muted)
            Text(value)
                .font(.system(size: 19, weight: .heavy))
                .monospacedDigit()
                .foregroundStyle(AppTheme.text)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .tacticalCard(cornerRadius: 12, padding: 12)
    }
}
