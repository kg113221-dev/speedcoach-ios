import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var vm: WorkoutViewModel

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            switch vm.activeScreen {
            case .hud:
                HUDView()
            case .report:
                ReportView(record: vm.selectedReportRecord)
            case .history:
                HistoryListView()
            }

            if let toast = vm.splitToast {
                VStack {
                    SplitToastView(toast: toast)
                        .padding(.horizontal, 14)
                        .padding(.top, 8)
                    Spacer()
                }
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(55)
            }

            if vm.isCountingDown {
                CountdownOverlayView(
                    count: vm.countdownValue,
                    onSkip: { vm.skipCountdown() }
                )
                .transition(.opacity)
                .zIndex(60)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: vm.splitToast)
        .animation(.easeInOut(duration: 0.2), value: vm.isCountingDown)
    }
}
