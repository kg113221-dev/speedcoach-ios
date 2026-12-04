import SwiftUI

struct HUDView: View {
    @EnvironmentObject private var vm: WorkoutViewModel

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 10) {
                    topBar
                    modeSwitcher

                    if vm.mode == .interval && !vm.isRunning {
                        intervalConfigCard
                    }

                    if vm.mode == .interval && vm.isRunning {
                        intervalLiveBanner
                    }

                    speedHeroCard
                    spmAndDistanceGrid
                    metronomeCard
                }
                .padding(.horizontal, 14)
                .padding(.top, 8)
                .padding(.bottom, 16)
            }
            .allowsHitTesting(!vm.isWaterLocked)

            bottomDock
        }
        .background(AppTheme.bg)
    }

    // MARK: - Top Bar

    private var topBar: some View {
        VStack(spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Text("🚣")
                    Text("SpeedCoach OC Pro")
                        .font(.system(size: 16, weight: .heavy))
                        .tracking(0.4)
                        .foregroundStyle(AppTheme.accent)
                }
                Spacer()
                Button {
                    vm.openHistory()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "clock.arrow.circlepath")
                        Text("紀錄")
                    }
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(AppTheme.text)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(AppTheme.card2)
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(AppTheme.border, lineWidth: 1))
                }
            }

            HStack(spacing: 6) {
                statusPill(
                    title: vm.gpsStatusText,
                    style: vm.gpsReady ? .ok : .warn
                ) {
                    vm.requestGPS()
                }

                statusPill(
                    title: vm.sensorStatusText,
                    style: vm.sensorActive ? .ok : .warn
                ) {
                    vm.startMotionSensor()
                }

                statusPill(
                    title: "靈敏度: \(vm.sensitivityTier.label)",
                    style: .sens
                ) {
                    vm.cycleSensitivity()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.bottom, 10)
        .overlay(alignment: .bottom) {
            Rectangle().fill(AppTheme.border).frame(height: 1)
        }
    }

    private enum PillStyle { case ok, warn, sens }

    private func statusPill(title: String, style: PillStyle, action: @escaping () -> Void) -> some View {
        let fg: Color
        let border: Color
        let bg: Color

        switch style {
        case .ok:
            fg = AppTheme.greenBright
            border = AppTheme.green.opacity(0.55)
            bg = AppTheme.card2
        case .warn:
            fg = AppTheme.amberBright
            border = AppTheme.amber.opacity(0.55)
            bg = AppTheme.card2
        case .sens:
            fg = AppTheme.accent
            border = AppTheme.accent.opacity(0.48)
            bg = AppTheme.accent.opacity(0.08)
        }

        return Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(fg)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(bg)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(border, lineWidth: 1))
        }
    }

    // MARK: - Mode Switcher

    private var modeSwitcher: some View {
        HStack(spacing: 8) {
            modeButton(.free)
            modeButton(.interval)
        }
    }

    private func modeButton(_ mode: WorkoutMode) -> some View {
        let active = vm.mode == mode
        return Button {
            vm.selectMode(mode)
        } label: {
            Text(mode.displayTitle)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(active ? AppTheme.accent : AppTheme.muted)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(active ? AppTheme.accent.opacity(0.12) : AppTheme.card)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(active ? AppTheme.accent : AppTheme.border, lineWidth: 1)
                )
        }
        .disabled(vm.isRunning)
    }

    // MARK: - Interval Config

    private var intervalConfigCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("間歇訓練設定（休息期間不計距離與報告數據）")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(AppTheme.accent)

            HStack(spacing: 8) {
                intervalStepperBox(
                    label: "組數 (Sets)",
                    value: vm.intervalSets,
                    unit: "",
                    onMinus: { vm.intervalSets = max(1, vm.intervalSets - 1) },
                    onPlus: { vm.intervalSets = min(50, vm.intervalSets + 1) }
                )

                intervalStepperBox(
                    label: "衝刺距離 (m)",
                    value: vm.intervalTargetDist,
                    unit: "",
                    onMinus: { vm.intervalTargetDist = max(20, vm.intervalTargetDist - 10) },
                    onPlus: { vm.intervalTargetDist = min(5000, vm.intervalTargetDist + 10) }
                )

                intervalStepperBox(
                    label: "組間休息 (秒)",
                    value: vm.intervalRestSec,
                    unit: "",
                    onMinus: { vm.intervalRestSec = max(5, vm.intervalRestSec - 5) },
                    onPlus: { vm.intervalRestSec = min(600, vm.intervalRestSec + 5) }
                )
            }
        }
        .tacticalCard(cornerRadius: 12, padding: 11)
    }

    private func intervalStepperBox(
        label: String,
        value: Int,
        unit: String,
        onMinus: @escaping () -> Void,
        onPlus: @escaping () -> Void
    ) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(AppTheme.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text("\(value)\(unit)")
                .font(.system(size: 17, weight: .heavy))
                .monospacedDigit()
                .foregroundStyle(AppTheme.text)

            HStack(spacing: 6) {
                Button(action: onMinus) {
                    Image(systemName: "minus")
                        .font(.system(size: 11, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                        .background(AppTheme.card2)
                        .foregroundStyle(AppTheme.text)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                Button(action: onPlus) {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                        .background(AppTheme.card2)
                        .foregroundStyle(AppTheme.text)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
            }
        }
        .padding(7)
        .frame(maxWidth: .infinity)
        .background(AppTheme.bg)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }

    // MARK: - Interval Live Banner

    private var intervalLiveBanner: some View {
        let isWork = vm.ivPhase == .work
        return Text(vm.intervalBannerText)
            .font(.system(size: 14, weight: .heavy))
            .monospacedDigit()
            .foregroundStyle(isWork ? AppTheme.greenBright : AppTheme.amberBright)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .background((isWork ? AppTheme.green : AppTheme.amber).opacity(0.16))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isWork ? AppTheme.green : AppTheme.amber, lineWidth: 1)
            )
    }

    // MARK: - Speed Hero

    private var speedHeroCard: some View {
        VStack(spacing: 4) {
            Text("速度 SPEED (KM/H)")
                .font(.system(size: 11, weight: .bold))
                .tracking(1.0)
                .foregroundStyle(AppTheme.muted)

            Text(String(format: "%.1f", vm.smoothedSpeedKmh))
                .font(.system(size: 66, weight: .black))
                .monospacedDigit()
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            HStack(spacing: 8) {
                Text("500M 配速: \(vm.paceText)")
                Text("|").foregroundStyle(AppTheme.border)
                Text(String(format: "最高: %.1f", vm.maxSpeedKmh))
            }
            .font(.system(size: 13, weight: .bold))
            .monospacedDigit()
            .foregroundStyle(AppTheme.accent)
        }
        .frame(maxWidth: .infinity)
        .tacticalCard(cornerRadius: 16, padding: 14)
    }

    // MARK: - SPM & Distance Grid

    private var spmAndDistanceGrid: some View {
        HStack(alignment: .top, spacing: 10) {
            // Left: SPM + Live Oscilloscope
            VStack(spacing: 4) {
                Text("槳頻 LIVE SPM")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(AppTheme.muted)

                Text("\(vm.currentSpm)")
                    .font(.system(size: 36, weight: .heavy))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.green)

                Text("總槳數: \(vm.totalStrokes)")
                    .font(.system(size: 11, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.muted)

                // Oscilloscope bar with red threshold marker
                VStack(spacing: 4) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 5)
                                .fill(Color(hex: 0x090D16))

                            RoundedRectangle(cornerRadius: 5)
                                .fill(vm.spmBarTriggered ? AppTheme.amber : AppTheme.green)
                                .frame(width: geo.size.width * vm.spmBarFillFraction)
                                .animation(.linear(duration: 0.05), value: vm.spmBarFillFraction)

                            Rectangle()
                                .fill(AppTheme.red)
                                .frame(width: 2)
                                .shadow(color: AppTheme.red, radius: 3)
                                .offset(x: geo.size.width * vm.sensitivityTier.thresholdFraction)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(AppTheme.border, lineWidth: 1)
                        )
                    }
                    .frame(height: 11)

                    HStack {
                        Text("波幅")
                        Spacer()
                        Text(String(format: "峰 %.2f / 門 %.2f", vm.hpHoriz, vm.sensitivityTier.thresh))
                    }
                    .font(.system(size: 10, weight: .medium))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.muted)
                }
                .padding(.top, 8)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .tacticalCard(cornerRadius: 14, padding: 12)

            // Right: Distance + DPS + Time
            VStack(spacing: 4) {
                Text("有效距離 DISTANCE")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(AppTheme.muted)

                Text("\(Int(vm.totalDistanceM.rounded()))")
                    .font(.system(size: 36, weight: .heavy))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.text)

                Text("公尺 (M) | DPS: \(vm.dpsText)m")
                    .font(.system(size: 11, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Divider()
                    .background(AppTheme.border)
                    .padding(.vertical, 5)

                Text("有效時間 TIME")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.0)
                    .foregroundStyle(AppTheme.muted)

                Text(FormatUtils.fmtTime(vm.workElapsedSec))
                    .font(.system(size: 21, weight: .heavy))
                    .monospacedDigit()
                    .foregroundStyle(AppTheme.text)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .tacticalCard(cornerRadius: 14, padding: 12)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Manual Metronome Card

    private var metronomeCard: some View {
        HStack(spacing: 10) {
            HStack(spacing: 10) {
                Circle()
                    .fill(vm.beatFlash ? AppTheme.accent : AppTheme.border)
                    .frame(width: 13, height: 13)
                    .scaleEffect(vm.beatFlash ? 1.35 : 1.0)
                    .shadow(color: vm.beatFlash ? AppTheme.accent : .clear, radius: 6)
                    .animation(.easeOut(duration: 0.08), value: vm.beatFlash)

                VStack(alignment: .leading, spacing: 2) {
                    Text("手動節拍器 (SPM)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(AppTheme.muted)
                    Text("\(vm.metroBpm) SPM")
                        .font(.system(size: 18, weight: .black))
                        .monospacedDigit()
                        .foregroundStyle(AppTheme.text)
                }
            }

            Spacer()

            HStack(spacing: 6) {
                Button("-1") {
                    vm.adjustMetronome(delta: -1)
                }
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(AppTheme.text)
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(AppTheme.card2)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppTheme.border, lineWidth: 1))

                Button("+1") {
                    vm.adjustMetronome(delta: 1)
                }
                .font(.system(size: 14, weight: .heavy))
                .foregroundStyle(AppTheme.text)
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(AppTheme.card2)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppTheme.border, lineWidth: 1))

                Button(vm.metroOn ? "節拍器: 開" : "節拍器: 關") {
                    vm.toggleMetronome()
                }
                .font(.system(size: 12, weight: .heavy))
                .foregroundStyle(vm.metroOn ? AppTheme.accent : AppTheme.muted)
                .padding(.horizontal, 11)
                .padding(.vertical, 8)
                .background(vm.metroOn ? AppTheme.accent.opacity(0.16) : AppTheme.card2)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(vm.metroOn ? AppTheme.accent : AppTheme.border, lineWidth: 1)
                )
            }
        }
        .tacticalCard(cornerRadius: 14, padding: 12)
    }

    // MARK: - Bottom Action Dock

    private var bottomDock: some View {
        VStack(spacing: 0) {
            Rectangle().fill(AppTheme.border).frame(height: 1)

            Group {
                if vm.isWaterLocked {
                    WaterLockBarView {
                        vm.disengageWaterLock()
                    }
                } else {
                    HStack(spacing: 8) {
                        Button {
                            vm.toggleStartStop()
                        } label: {
                            Text(vm.isRunning ? "⏹ 結束 & 報告" : "▶ 開始訓練")
                                .font(.system(size: 15, weight: .black))
                                .foregroundStyle(vm.isRunning ? .white : Color(hex: 0x052E16))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(vm.isRunning ? AppTheme.red : AppTheme.green)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        Button {
                            vm.engageWaterLock()
                        } label: {
                            Text("🔒 鎖定")
                                .font(.system(size: 14, weight: .heavy))
                                .foregroundStyle(AppTheme.text)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 14)
                                .background(AppTheme.card2)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(AppTheme.border, lineWidth: 1)
                                )
                        }

                        Button {
                            vm.openCurrentReport()
                        } label: {
                            Text("📊 報告")
                                .font(.system(size: 14, weight: .heavy))
                                .foregroundStyle(AppTheme.accent)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 14)
                                .background(AppTheme.card2)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(AppTheme.border, lineWidth: 1)
                                )
                        }
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)
            .padding(.bottom, 12)
        }
        .background(AppTheme.bg.opacity(0.96))
    }
}
