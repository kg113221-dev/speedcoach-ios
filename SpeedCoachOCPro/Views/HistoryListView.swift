import SwiftUI

struct HistoryListView: View {
    @EnvironmentObject private var vm: WorkoutViewModel
    @State private var shareItem: ShareableURL?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("🗂️ 本機歷史紀錄")
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundStyle(AppTheme.accent)

                Spacer()

                Button {
                    vm.backToHUD()
                } label: {
                    Text("← 返回訓練")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(AppTheme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(AppTheme.accent.opacity(0.08))
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(AppTheme.accent.opacity(0.45), lineWidth: 1))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .overlay(alignment: .bottom) {
                Rectangle().fill(AppTheme.border).frame(height: 1)
            }

            if vm.historyRecords.isEmpty {
                VStack(spacing: 12) {
                    Spacer()
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 42))
                        .foregroundStyle(AppTheme.border)
                    Text("尚無本機訓練紀錄")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(AppTheme.muted)
                    Text("完成自由划或間歇衝刺訓練後會自動儲存在本機")
                        .font(.system(size: 12))
                        .foregroundStyle(AppTheme.muted.opacity(0.8))
                    Spacer()
                }
                .padding(24)
            } else {
                List {
                    ForEach(vm.historyRecords) { rec in
                        Button {
                            vm.openRecordReport(rec)
                        } label: {
                            historyRow(rec)
                        }
                        .listRowBackground(AppTheme.bg)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 5, leading: 14, bottom: 5, trailing: 14))
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                vm.deleteHistoryRecord(rec)
                            } label: {
                                Label("刪除", systemImage: "trash")
                            }
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: false) {
                            Button {
                                if let url = ExportManager.makeCSVFile(for: rec) {
                                    shareItem = ShareableURL(url: url)
                                }
                            } label: {
                                Label("CSV", systemImage: "doc.text")
                            }
                            .tint(AppTheme.green)

                            Button {
                                if let url = ExportManager.makeGPXFile(for: rec) {
                                    shareItem = ShareableURL(url: url)
                                }
                            } label: {
                                Label("GPX", systemImage: "map")
                            }
                            .tint(AppTheme.accent)
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .background(AppTheme.bg)
            }
        }
        .background(AppTheme.bg)
        .sheet(item: $shareItem) { item in
            ShareSheet(items: [item.url])
        }
    }

    private func historyRow(_ rec: WorkoutRecord) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(rec.mode.shortBadge)
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundStyle(rec.mode == .interval ? AppTheme.amberBright : AppTheme.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background((rec.mode == .interval ? AppTheme.amber : AppTheme.accent).opacity(0.14))
                    .clipShape(Capsule())

                Text(FormatUtils.historyDateFormatter.string(from: rec.date))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(AppTheme.muted)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(AppTheme.muted)
            }

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("距離")
                        .font(.system(size: 10))
                        .foregroundStyle(AppTheme.muted)
                    Text("\(Int(rec.totalDistanceM.rounded())) m")
                        .font(.system(size: 17, weight: .black))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("時間")
                        .font(.system(size: 10))
                        .foregroundStyle(AppTheme.muted)
                    Text(FormatUtils.fmtTime(rec.workElapsedSec))
                        .font(.system(size: 15, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.text)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("均速")
                        .font(.system(size: 10))
                        .foregroundStyle(AppTheme.muted)
                    Text(String(format: "%.1f", rec.avgSpeedKmh))
                        .font(.system(size: 15, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.accent)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("SPM")
                        .font(.system(size: 10))
                        .foregroundStyle(AppTheme.muted)
                    Text("\(rec.avgSpm)")
                        .font(.system(size: 15, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.greenBright)
                }

                Spacer()
            }
        }
        .tacticalCard(cornerRadius: 12, padding: 12)
    }
}
