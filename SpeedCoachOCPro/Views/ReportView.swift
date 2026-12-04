import SwiftUI
import UIKit

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct ShareableURL: Identifiable {
    let id = UUID()
    let url: URL
}

struct ReportView: View {
    @EnvironmentObject private var vm: WorkoutViewModel
    let record: WorkoutRecord

    @State private var selectedPage: Int = 1
    @State private var shareItem: ShareableURL?
    @State private var showFullscreenMap: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            // Top bar
            HStack(spacing: 8) {
                Text("📊 訓練分析報告")
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundStyle(AppTheme.accent)

                Spacer()

                Button {
                    vm.openHistory()
                } label: {
                    Text("歷史紀錄")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(AppTheme.text)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(AppTheme.card2)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(AppTheme.border, lineWidth: 1))
                }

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

            // 4-Page Navigation Tabs
            HStack(spacing: 6) {
                reportTab(page: 1, title: "1. 總結")
                reportTab(page: 2, title: "2. 數據/地圖")
                reportTab(page: 3, title: "3. 分段數據")
                reportTab(page: 4, title: "4. 速度圖表")
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            // Active Page Body
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    switch selectedPage {
                    case 1:
                        ReportSummaryPage(
                            record: record,
                            onExportCSV: {
                                if let url = ExportManager.makeCSVFile(for: record) {
                                    shareItem = ShareableURL(url: url)
                                }
                            },
                            onExportGPX: {
                                if let url = ExportManager.makeGPXFile(for: record) {
                                    shareItem = ShareableURL(url: url)
                                }
                            },
                            onOpenHistory: {
                                vm.openHistory()
                            }
                        )
                    case 2:
                        ReportMetricsMapPage(
                            record: record,
                            onExpandMap: {
                                showFullscreenMap = true
                            }
                        )
                    case 3:
                        ReportSplitsPage(record: record)
                    default:
                        ReportChartsPage(record: record)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 28)
            }
        }
        .background(AppTheme.bg)
        .sheet(item: $shareItem) { item in
            ShareSheet(items: [item.url])
        }
        .fullScreenCover(isPresented: $showFullscreenMap) {
            FullscreenMapView(record: record)
        }
    }

    private func reportTab(page: Int, title: String) -> some View {
        let active = selectedPage == page
        return Button {
            selectedPage = page
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(active ? AppTheme.accent : AppTheme.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(active ? AppTheme.accent.opacity(0.14) : AppTheme.card)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(active ? AppTheme.accent : AppTheme.border, lineWidth: 1)
                )
        }
    }
}
