import SwiftUI

struct ReportSplitsPage: View {
    let record: WorkoutRecord
    @State private var splitStepM: Int = 100

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if record.mode == .free {
                HStack(spacing: 8) {
                    stepButton(step: 100, title: "每 100 公尺分段")
                    stepButton(step: 500, title: "每 500 公尺分段")
                }
            } else {
                Text("間歇衝刺各組獨立成績（已排除組間休息）")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(AppTheme.accent)
            }

            VStack(spacing: 0) {
                // Table Header
                HStack(spacing: 0) {
                    headerCell(record.mode == .interval ? "組別" : "分段", widthRatio: 1.3)
                    headerCell("時間")
                    headerCell("距離")
                    headerCell("平均配速")
                    headerCell("SPM")
                }
                .padding(.vertical, 10)
                .background(AppTheme.card2)

                Rectangle().fill(AppTheme.border).frame(height: 1)

                // Table Rows
                if record.mode == .interval {
                    if record.sprintRecords.isEmpty {
                        emptyRow("尚無完成衝刺紀錄")
                    } else {
                        ForEach(record.sprintRecords) { sp in
                            splitDataRow(
                                col1: "Sprint #\(sp.setNumber)",
                                col2: FormatUtils.fmtTime(sp.timeSec),
                                col3: "\(sp.distanceM)m",
                                col4: sp.pace,
                                col5: "\(sp.spm)",
                                boldFirst: true
                            )
                        }
                    }
                } else {
                    let rows = record.computeFreeSplits(stepM: splitStepM)
                    if rows.isEmpty {
                        emptyRow("尚無足夠距離數據")
                    } else {
                        ForEach(rows) { row in
                            splitDataRow(
                                col1: row.label,
                                col2: row.timeStr,
                                col3: row.distanceStr,
                                col4: row.paceStr,
                                col5: row.spmStr,
                                boldFirst: false
                            )
                        }
                    }
                }
            }
            .background(AppTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(AppTheme.border, lineWidth: 1)
            )
        }
    }

    private func stepButton(step: Int, title: String) -> some View {
        let active = splitStepM == step
        return Button {
            splitStepM = step
        } label: {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(active ? AppTheme.accent : AppTheme.muted)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(active ? AppTheme.accent.opacity(0.12) : AppTheme.card)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(active ? AppTheme.accent : AppTheme.border, lineWidth: 1)
                )
        }
    }

    private func headerCell(_ text: String, widthRatio: CGFloat = 1.0) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(AppTheme.muted)
            .frame(maxWidth: .infinity)
            .layoutPriority(widthRatio > 1 ? 1 : 0)
    }

    private func splitDataRow(
        col1: String,
        col2: String,
        col3: String,
        col4: String,
        col5: String,
        boldFirst: Bool
    ) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                Text(col1)
                    .font(.system(size: 12, weight: boldFirst ? .heavy : .semibold))
                    .foregroundStyle(boldFirst ? AppTheme.accent : AppTheme.text)
                    .frame(maxWidth: .infinity)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Text(col2)
                    .font(.system(size: 13, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.text)
                    .frame(maxWidth: .infinity)

                Text(col3)
                    .font(.system(size: 13, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.text)
                    .frame(maxWidth: .infinity)

                Text(col4)
                    .font(.system(size: 13, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.accent)
                    .frame(maxWidth: .infinity)

                Text(col5)
                    .font(.system(size: 13, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.greenBright)
                    .frame(maxWidth: .infinity)
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 4)

            Rectangle().fill(AppTheme.border.opacity(0.7)).frame(height: 1)
        }
    }

    private func emptyRow(_ msg: String) -> some View {
        Text(msg)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(AppTheme.muted)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
    }
}
