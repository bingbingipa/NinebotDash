#if os(iOS)
import SwiftUI
import UIKit

#if canImport(NinebotDashCore)
import NinebotDashCore
#endif

// MARK: - Design tokens (mirrors Android `DashColors` / `DashShapes`)

enum DS {
    static let bg = Color(hex: 0x0B0E14)
    static let surface = Color(hex: 0x151A23)
    static let surfaceHigh = Color(hex: 0x1D2330)
    static let border = Color.white.opacity(0.08)
    static let separator = Color.white.opacity(0.07)

    static let cyan = Color(hex: 0x22D3EE)
    static let blue = Color(hex: 0x60A5FA)
    static let green = Color(hex: 0x34D399)
    static let amber = Color(hex: 0xFBBF24)
    static let red = Color(hex: 0xEF4444)
    static let purple = Color(hex: 0xA78BFA)

    static let textPrimary = Color(hex: 0xF1F5F9)
    static let textSecondary = Color(hex: 0x94A3B8)
    static let textTertiary = Color(hex: 0x64748B)
    static let onCyan = Color(hex: 0x04141A)

    static let cardRadius: CGFloat = 20
    static let innerRadius: CGFloat = 14
    static let smallRadius: CGFloat = 10
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

// MARK: - Home

struct ContentView: View {
    @Environment(\.openURL) private var openURL
    @StateObject private var controller = DashboardController()
    @State private var showSettings = false
    @State private var showBLESettings = false
    @State private var showControllerSettings = false
    @State private var showBatterySettings = false
    @State private var showNavigationSheet = false
    @State private var showThemeGallery = false
    @State private var showLogs = false
    @State private var confirmResetTrip = false
    @State private var copiedURLHint = false
    @State private var copiedLogHint = false
    @State private var exportedShareItem: ShareableURL?

    var body: some View {
        ZStack {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        if controller.isUpdateAvailable && !controller.updateBannerDismissed,
                           let release = controller.latestReleaseInfo {
                            updateNotificationBanner(release: release)
                        }
                        heroCard
                        streamAlerts

                        SectionHeader(title: "仪表主题") {
                            Button {
                                showThemeGallery = true
                            } label: {
                                HStack(spacing: 4) {
                                    Text(controller.selectedTheme.displayName)
                                        .font(.footnote.weight(.semibold))
                                        .foregroundStyle(DS.cyan)
                                    Text("· 画廊")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(DS.textSecondary)
                                    Image(systemName: "chevron.right")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(DS.textTertiary)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(DS.surface)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(DS.border, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                        ThemeStrip(selected: controller.selectedTheme) { controller.selectedTheme = $0 }

                        liveTelemetrySection

                        SectionHeader(title: "车辆与导航")
                        GroupCard {
                            navigationRow
                            RowDivider()
                            bleRow
                            if controller.externalControllerConfig.enabled {
                                RowDivider()
                                externalControllerRow
                            }
                            RowDivider()
                            batteryRow
                        }

                        SectionHeader(title: "工具")
                        GroupCard {
                            SwitchRow(
                                title: "模拟骑行",
                                subtitle: controller.isDemoMode ? "正在用模拟数据驱动仪表，上车前请关闭" : "在家预览主题动态效果时开启",
                                icon: "gauge.with.dots.needle.67percent",
                                tint: DS.purple,
                                accent: DS.purple,
                                isOn: $controller.isDemoMode
                            )
                            if controller.isDemoMode {
                                RowDivider()
                                SwitchRow(
                                    title: "模拟胎压胎温",
                                    subtitle: "预览仪表优先显示的 F / R 前后轮胎压与胎温组件",
                                    icon: "tirepressure",
                                    tint: DS.cyan,
                                    accent: DS.cyan,
                                    isOn: $controller.demoTirePressureEnabled
                                )
                            }
                            RowDivider()
                            webPreviewRows
                            RowDivider()
                            ListRow(
                                title: "清零 App 行程统计",
                                subtitle: "重置本机行程里程、极速与功率峰值",
                                icon: "arrow.counterclockwise",
                                tint: DS.amber,
                                action: { confirmResetTrip = true }
                            )
                            RowDivider()
                            logsRows
                        }

                        Text("NinebotDash v\(controller.currentAppShortVersion)　开源免费，谨防倒卖")
                            .font(.caption)
                            .foregroundStyle(DS.textTertiary)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 8)
                            .padding(.bottom, 4)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 12)
                }
                .scrollIndicators(.hidden)
                .background(DS.bg.ignoresSafeArea())
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    streamActionBar
                }
                .navigationTitle("NinebotDash")
                .navigationBarTitleDisplayMode(.large)
                .toolbarBackground(DS.bg, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "gearshape")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(DS.textPrimary)
                        }
                        .accessibilityLabel("设置")
                    }
                }
                .confirmationDialog("清零本次里程？", isPresented: $confirmResetTrip, titleVisibility: .visible) {
                    Button("清零", role: .destructive) { controller.resetTrip() }
                    Button("取消", role: .cancel) {}
                } message: {
                    Text("将重置本次行程的里程、极速与功率峰值，此操作无法撤销。")
                }
                .sheet(isPresented: $showSettings) {
                    SettingsSheet(
                        controller: controller,
                        onOpenBLESettings: { presentAfterSettings { showBLESettings = true } },
                        onOpenControllerSettings: { presentAfterSettings { showControllerSettings = true } },
                        onOpenBatterySettings: { presentAfterSettings { showBatterySettings = true } },
                        onOpenNavigationSettings: { presentAfterSettings { showNavigationSheet = true } },
                        onOpenWelcomeNotice: { presentAfterSettings { controller.reopenWelcomeNotice() } }
                    )
                }
                .sheet(isPresented: $showBLESettings) {
                    BLESettingsView(controller: controller)
                }
                .sheet(isPresented: $showControllerSettings) {
                    ExternalControllerSettingsView(controller: controller)
                }
                .sheet(isPresented: $showBatterySettings) {
                    BatterySettingsView(controller: controller)
                }
                .sheet(isPresented: $showNavigationSheet) {
                    NavigationSheetView(controller: controller)
                }
                .sheet(isPresented: $showThemeGallery) {
                    ThemeGalleryView(controller: controller)
                }
                .sheet(item: $exportedShareItem) { item in
                    ActivityShareSheet(items: [item.url]) {
                        exportedShareItem = nil
                    }
                    .ignoresSafeArea()
                }
            }
            .tint(DS.cyan)

            if controller.showWelcomeNotice {
                WelcomeNoticeOverlay {
                    controller.dismissWelcomeNotice()
                }
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: controller.showWelcomeNotice)
        .onAppear {
            controller.onHomeAppear()
        }
    }

    private func presentAfterSettings(_ action: @escaping () -> Void) {
        showSettings = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25, execute: action)
    }

    // MARK: Update banner

    private func updateNotificationBanner(release: AppReleaseInfo) -> some View {
        HStack(spacing: 12) {
            IconTile(systemName: "arrow.down.circle.fill", tint: DS.cyan)
            VStack(alignment: .leading, spacing: 2) {
                Text("发现新版本 \(release.tagName)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(DS.textPrimary)
                Text("当前 v\(controller.currentAppShortVersion)")
                    .font(.caption)
                    .foregroundStyle(DS.textSecondary)
            }
            Spacer(minLength: 4)
            PillButton(title: "更新") {
                if let url = URL(string: AppUpdateChecker.sanitizedReleaseURL(release.releaseURL)) {
                    openURL(url)
                }
            }
            Button {
                controller.dismissUpdateBanner()
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(DS.textTertiary)
                    .frame(width: 28, height: 28)
            }
            .accessibilityLabel("关闭更新提示")
        }
        .padding(.leading, 14)
        .padding(.trailing, 8)
        .padding(.vertical, 12)
        .background(DS.surface)
        .clipShape(RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous)
                .stroke(DS.cyan.opacity(0.35), lineWidth: 1)
        )
    }

    // MARK: Hero

    private var streamStatusColor: Color {
        if controller.isStreamingToNinebot {
            if controller.zxMotoStatusText.contains("已协商") || controller.zxMotoStatusText.contains("编码器就绪") { return DS.green }
            if controller.zxMotoStatusText.contains("失败") || controller.zxMotoStatusText.contains("超时") { return DS.red }
            return DS.amber
        }
        return DS.textTertiary
    }

    private var streamStatusTitle: String {
        controller.isStreamingToNinebot ? controller.zxMotoStatusText : "未投屏"
    }

    private var streamStatusDetail: String {
        if controller.isStreamingToNinebot {
            return "目标仪表：\(controller.targetIP)"
        }
        if controller.hasEverConnectedBLE, let detected = controller.detectedDashboardWiFi {
            return "已检测到仪表 Wi-Fi（\(detected.gatewayIP)）"
                + (controller.hasValidBLECredentials ? "，开始投屏时同步连接蓝牙" : "")
        }
        if controller.hasValidBLECredentials && !isBLEKeyInvalid {
            return "已配置蓝牙凭证，开始投屏时会自动连接车辆"
        }
        return "开启仪表投屏后，先上划关闭「九号出行」再点下方按钮"
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .top) {
                LiveDashboardPreviewCanvas(store: controller.previewStore)
                    .aspectRatio(848.0 / 480.0, contentMode: .fit)
                HStack(spacing: 6) {
                    if controller.isStreamingToNinebot {
                        OverlayBadge(text: "投屏中", dotColor: streamStatusColor)
                    }
                    OverlayBadge(text: controller.dashboardModel.shortBadge)
                    Spacer()
                    OverlayBadge(text: sourceBadgeTitle, dotColor: sourceBadgeColor)
                }
                .padding(8)
            }

            HStack(spacing: 10) {
                StatusDot(color: streamStatusColor, size: 9)
                VStack(alignment: .leading, spacing: 2) {
                    Text(streamStatusTitle)
                        .font(.headline)
                        .foregroundStyle(DS.textPrimary)
                        .lineLimit(1)
                    Text(streamStatusDetail)
                        .font(.footnote)
                        .foregroundStyle(DS.textSecondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 6)
            .padding(.top, 12)
            .padding(.bottom, 4)

            if controller.isStreamingToNinebot {
                streamStatsPills
                    .padding(.horizontal, 6)
                    .padding(.top, 6)
                    .padding(.bottom, 4)
            }
        }
        .padding(10)
        .background(DS.surface)
        .clipShape(RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous)
                .stroke(DS.border, lineWidth: 1)
        )
    }

    private var streamStatsPills: some View {
        let s = controller.streamStats
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                PillLabel(text: String(format: "%.1f FPS", s.currentFps), color: DS.textSecondary, monospaced: true)
                PillLabel(text: String(format: "%.0f kbps", s.currentKbps), color: DS.textSecondary, monospaced: true)
                if s.currentRttMs > 0 {
                    PillLabel(text: String(format: "延迟 %.0f ms", s.currentRttMs), color: DS.textSecondary, monospaced: true)
                }
                PillLabel(text: "已发 \(s.framesSent) 帧", color: DS.textSecondary, monospaced: true)
                if s.congestionLevel > 0 {
                    PillLabel(text: "降档排空中", color: DS.amber)
                }
                if s.socketRecoveryCount > 0 {
                    PillLabel(text: "自愈 \(s.socketRecoveryCount) 次", color: DS.amber)
                }
            }
        }
    }

    @ViewBuilder
    private var streamAlerts: some View {
        if controller.isStreamingToNinebot && controller.streamStats.unsupportedDashboardDetected {
            let suggested = controller.streamStats.suggestedDashboardModel
            AlertCard(
                icon: "xmark.octagon.fill",
                color: DS.red,
                title: "仪表尺寸不匹配",
                message: controller.streamStats.unsupportedDashboardMessage ?? "检测到仪表尺寸设置不匹配，请在设置中切换对应尺寸。",
                actionTitle: suggested.map { "切换为\($0.shortActionTitle)并重连" },
                actionIcon: "arrow.left.arrow.right",
                actionForeground: .white,
                action: suggested.map { model in { controller.switchDashboardModel(model) } }
            )
        }
        if controller.isStreamingToNinebot && controller.streamStats.portConflictDetected {
            AlertCard(
                icon: "exclamationmark.triangle.fill",
                color: DS.amber,
                title: "「九号出行」仍在占用投屏通道",
                message: "仪表可能黑屏、卡顿或断联。\n推荐：后台上划关闭「九号出行」，再点下方按钮重新接管。\n若关闭后车机会退出投屏：先停止投屏，启动本 App 占位后再开官方投屏切回，并在设置中开启「防官方投屏抢屏」。",
                actionTitle: "重新接管投屏",
                actionIcon: "arrow.triangle.2.circlepath",
                actionForeground: .black,
                action: { controller.retryExclusivePortRebind() }
            )
        }
    }

    // MARK: Live telemetry

    @ViewBuilder
    private var liveTelemetrySection: some View {
        let bleOn = controller.bleState.isConnected
        let ctrlOn = controller.controllerState.isConnected
        if bleOn || ctrlOn {
            SectionHeader(title: "实时数据") {
                PillLabel(
                    text: bleOn ? "车辆蓝牙" : controller.externalControllerConfig.kind.shortBadge,
                    color: DS.cyan
                )
            }
            if bleOn {
                let d = controller.bleTelemetry
                let power = Self.splitPower(d.powerWatts)
                let battery = batteryMetric
                let rangeVal = d.preferredRangeKm(mode: controller.vehicleProfile.rangeMode)
                HStack(spacing: 8) {
                    MetricTile(label: "车速", value: d.speedKmh.map { String(format: "%.1f", $0) } ?? "--", unit: "km/h", accent: DS.cyan)
                    MetricTile(label: "功率", value: power.value, unit: power.unit)
                    MetricTile(label: "电量", value: battery.value, unit: battery.unit, accent: DS.green)
                    MetricTile(label: "续航", value: rangeVal.map { String(format: "%.1f", $0) } ?? "--", unit: "km")
                }
                if d.tirePressure.hasSamples || d.tripDistanceKm != nil || d.tripDurationSec != nil {
                    HStack(spacing: 8) {
                        if d.tirePressure.hasSamples {
                            let fp = d.tirePressure.frontPressureBar.map { String(format: "%.1f", $0) } ?? "--"
                            let ft = d.tirePressure.frontTemperatureC.map { String(format: " · %.0f℃", $0) } ?? ""
                            let rp = d.tirePressure.rearPressureBar.map { String(format: "%.1f", $0) } ?? "--"
                            let rt = d.tirePressure.rearTemperatureC.map { String(format: " · %.0f℃", $0) } ?? ""
                            MetricTile(label: "前轮胎压", value: fp, unit: "bar\(ft)", accent: DS.cyan)
                            MetricTile(label: "后轮胎压", value: rp, unit: "bar\(rt)", accent: DS.cyan)
                        }
                        if let gDist = d.tripDistanceKm {
                            MetricTile(label: "原车里程", value: String(format: "%.1f", gDist), unit: "km", accent: DS.green)
                        }
                        if let gDur = d.tripDurationSec {
                            let sec = max(0, Int(gDur))
                            let durStr = sec >= 3600
                                ? String(format: "%d:%02d:%02d", sec / 3600, (sec % 3600) / 60, sec % 60)
                                : String(format: "%02d:%02d", sec / 60, sec % 60)
                            MetricTile(label: "运行时长", value: durStr, unit: "")
                        }
                    }
                }
                if controller.hasEverConnectedBLE && controller.bleProjectionTriggerEnabled {
                    Text("自动开屏：\(controller.tftProjectionState.statusText)")
                        .font(.caption)
                        .foregroundStyle(controller.tftProjectionState.isActiveOrStarting ? DS.green : DS.textSecondary)
                        .padding(.leading, 4)
                }
            } else {
                let t = controller.controllerTelemetry
                let power = Self.splitPower(t.powerWatts)
                HStack(spacing: 8) {
                    MetricTile(label: "车速", value: t.speedKmh.map { String(format: "%.1f", $0) } ?? "--", unit: "km/h", accent: DS.cyan)
                    MetricTile(label: "功率", value: power.value, unit: power.unit)
                    MetricTile(label: "电压", value: t.packVoltageVolts.map { String(format: "%.1f", $0) } ?? "--", unit: "V", accent: DS.green)
                }
            }
        }
    }

    private var batteryMetric: (value: String, unit: String) {
        let b = controller.resolvedBattery
        if let pct = b.percent { return ("\(b.isEstimated ? "~" : "")\(pct)", "%") }
        if let v = b.voltageVolts { return (String(format: "%.1f", v), "V") }
        return ("--", "%")
    }

    private static func splitPower(_ watts: Double?) -> (value: String, unit: String) {
        guard let watts, watts.isFinite else { return ("--", "W") }
        let rounded = watts.rounded()
        if abs(rounded) >= 1000 { return (String(format: "%.1f", rounded / 1000), "kW") }
        return (String(format: "%.0f", rounded), "W")
    }

    // MARK: Vehicle & navigation rows

    private var navTint: Color {
        switch controller.navHUDState.status {
        case .navigating: return DS.cyan
        case .rerouting, .planning: return DS.amber
        case .arrived: return DS.green
        case .error: return DS.red
        case .idle: return controller.amapKeyConfigured ? DS.cyan : DS.textTertiary
        }
    }

    private var navigationRow: some View {
        let active = controller.isNavigationActive
        let subtitle: String = active
            ? "前往 \(controller.navHUDState.destinationName)"
            : (controller.amapKeyConfigured ? "已就绪，搜索目的地即可开始" : "需先填写你自己的高德 Key")
        let buttonTitle = active ? "换地点" : (controller.amapKeyConfigured ? "去哪儿" : "去配置")
        return VStack(alignment: .leading, spacing: 0) {
            ListRow(
                title: "高德骑行导航",
                subtitle: subtitle,
                subtitleColor: active ? DS.textPrimary : DS.textSecondary,
                subtitleLineLimit: 1,
                icon: "location.north.line.fill",
                tint: navTint,
                badge: controller.navTravelMode.shortLabel,
                action: { showNavigationSheet = true }
            ) {
                PillButton(title: buttonTitle, filled: !active) { showNavigationSheet = true }
            }
            if active {
                VStack(alignment: .leading, spacing: 10) {
                    Text(controller.navigationSummaryLine)
                        .font(.footnote.weight(.medium).monospacedDigit())
                        .foregroundStyle(navTint)
                    HStack(spacing: 8) {
                        if !controller.selectedTheme.capabilities.supportsNavigation {
                            SecondaryButton(title: "切到导航仪表", color: DS.cyan) {
                                controller.selectedTheme = .navHud
                            }
                        }
                        SecondaryButton(title: "结束导航", color: DS.red) {
                            controller.stopNavigation()
                        }
                    }
                }
                .padding(.leading, 64)
                .padding(.trailing, 16)
                .padding(.bottom, 14)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.easeInOut(duration: 0.2), value: active)
    }

    private var isBLEKeyInvalid: Bool {
        if case .keyInvalid = controller.bleState { return true }
        return false
    }

    private var bleTint: Color {
        switch controller.bleState {
        case .connected: return DS.green
        case .connecting, .authenticating, .reconnecting: return DS.amber
        case .keyInvalid, .error: return DS.red
        case .disconnected: return DS.blue
        }
    }

    private var bleSubtitleColor: Color {
        switch controller.bleState {
        case .keyInvalid, .error: return DS.red
        case .connected: return DS.green
        default: return DS.textSecondary
        }
    }

    private var bleRow: some View {
        let needsSetup = !controller.hasValidBLECredentials && !controller.isBLEActive
        return ListRow(
            title: "九号车辆蓝牙",
            subtitle: needsSetup ? "未导入凭证，不影响手机测速" : controller.bleState.statusText,
            subtitleColor: bleSubtitleColor,
            icon: "antenna.radiowaves.left.and.right",
            tint: bleTint,
            action: { showBLESettings = true }
        ) {
            if needsSetup {
                PillButton(title: "配置", filled: false) { showBLESettings = true }
            } else if controller.isBLEActive {
                PillButton(title: "断开", color: DS.red, filled: false) { controller.toggleBLEConnection() }
            } else {
                PillButton(title: "连接") { controller.toggleBLEConnection() }
            }
        }
    }

    private var externalControllerRow: some View {
        let cfg = controller.externalControllerConfig
        let tint: Color = {
            switch controller.controllerState {
            case .connected: return DS.green
            case .scanning, .connecting, .reconnecting: return DS.amber
            case .error: return DS.red
            case .disconnected: return DS.purple
            }
        }()
        let subtitleColor: Color = {
            switch controller.controllerState {
            case .connected: return DS.green
            case .error: return DS.red
            default: return DS.textSecondary
            }
        }()
        let subtitle: String = {
            if controller.controllerState.isConnected { return controller.controllerState.statusText }
            if !cfg.isDeviceConfigured { return "尚未选择控制器，点此扫描" }
            if let summary = cfg.lastAutoSyncedSummary, !summary.isEmpty { return "已同步：\(summary)" }
            return controller.controllerState.statusText
        }()
        return ListRow(
            title: "外接控制器",
            subtitle: subtitle,
            subtitleColor: subtitleColor,
            icon: "cpu",
            tint: tint,
            badge: cfg.kind.displayName,
            badgeColor: DS.purple,
            action: { showControllerSettings = true }
        ) {
            if !cfg.isDeviceConfigured && !controller.isControllerActive {
                PillButton(title: "配置", filled: false) { showControllerSettings = true }
            } else if controller.isControllerActive {
                PillButton(title: "断开", color: DS.red, filled: false) { controller.toggleExternalControllerConnection() }
            } else {
                PillButton(title: "连接") { controller.toggleExternalControllerConnection() }
            }
        }
    }

    private var batteryRow: some View {
        let b = controller.resolvedBattery
        let info: (String, Color) = {
            if controller.bmsConfig.enabled {
                if b.sourceKind == .smartBMS { return ("蓝牙 BMS：\(b.summaryText)", DS.green) }
                return ("蓝牙 BMS：\(controller.bmsState.statusText)", controller.bmsState.isConnected ? DS.green : DS.amber)
            }
            if controller.batterySettings.xiaohaEnabled {
                if b.sourceKind == .xiaohaBLE { return ("小哈锂电：\(b.summaryText)", DS.green) }
                return ("小哈锂电：等待电量广播…", DS.amber)
            }
            if controller.bleState.isConnected { return (b.summaryText, DS.green) }
            if b.sourceKind == .none { return ("未接入（可连车辆蓝牙、蓝牙 BMS 或小哈锂电）", DS.textSecondary) }
            return (b.summaryText, DS.textSecondary)
        }()
        return ListRow(
            title: "电量与电压",
            subtitle: info.0,
            subtitleColor: info.1,
            icon: "battery.75percent",
            tint: DS.green,
            action: { showBatterySettings = true }
        )
    }

    // MARK: Tools

    @ViewBuilder
    private var webPreviewRows: some View {
        SwitchRow(
            title: "网页预览",
            subtitle: controller.isPreviewServerRunning ? "同一局域网的浏览器可查看画面、切主题、下载日志" : "在电脑浏览器查看实时画面与诊断日志",
            icon: "globe",
            tint: DS.cyan,
            accent: DS.cyan,
            isOn: Binding(
                get: { controller.isPreviewServerRunning },
                set: { _ in controller.togglePreviewServer() }
            )
        )
        if controller.isPreviewServerRunning {
            HStack(spacing: 6) {
                Text(controller.httpPreviewURLString)
                    .font(.footnote.monospaced())
                    .foregroundStyle(DS.cyan)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(DS.bg)
                    .clipShape(RoundedRectangle(cornerRadius: DS.smallRadius, style: .continuous))
                Button {
                    UIPasteboard.general.string = controller.httpPreviewURLString
                    copiedURLHint = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copiedURLHint = false }
                } label: {
                    Image(systemName: copiedURLHint ? "checkmark" : "doc.on.doc")
                        .font(.subheadline)
                        .foregroundStyle(copiedURLHint ? DS.green : DS.textSecondary)
                        .frame(width: 36, height: 36)
                }
                .accessibilityLabel("复制地址")
                if let url = URL(string: "http://127.0.0.1:\(controller.activeHttpPort)") {
                    Link(destination: url) {
                        Image(systemName: "arrow.up.right.square")
                            .font(.subheadline)
                            .foregroundStyle(DS.textSecondary)
                            .frame(width: 36, height: 36)
                    }
                    .accessibilityLabel("本机打开")
                }
            }
            .padding(.leading, 64)
            .padding(.trailing, 10)
            .padding(.bottom, 12)
        }
    }

    @ViewBuilder
    private var logsRows: some View {
        ListRow(
            title: "诊断日志",
            subtitle: "\(controller.logs.count) 条记录，遇到问题可导出反馈",
            icon: "doc.text.magnifyingglass",
            tint: DS.textSecondary,
            showChevron: false,
            action: { withAnimation(.easeInOut(duration: 0.2)) { showLogs.toggle() } }
        ) {
            Image(systemName: "chevron.down")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(DS.textTertiary)
                .rotationEffect(.degrees(showLogs ? 180 : 0))
        }
        if showLogs {
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Button {
                        guard exportedShareItem == nil,
                              let url = controller.exportDiagnosticFileURL() else { return }
                        exportedShareItem = ShareableURL(url: url)
                    } label: {
                        Label("导出", systemImage: "square.and.arrow.up")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .background(DS.cyan)
                            .foregroundStyle(DS.onCyan)
                            .clipShape(RoundedRectangle(cornerRadius: DS.smallRadius, style: .continuous))
                    }
                    SecondaryButton(title: copiedLogHint ? "已复制" : "复制", icon: "doc.on.doc", color: DS.textPrimary) {
                        UIPasteboard.general.string = controller.exportDiagnosticText()
                        copiedLogHint = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { copiedLogHint = false }
                    }
                    SecondaryButton(title: "清空", icon: "trash", color: DS.red) {
                        controller.clearLogs()
                    }
                }
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 4) {
                            if controller.logs.isEmpty {
                                Text("暂无诊断日志")
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(DS.textSecondary)
                            }
                            ForEach(Array(controller.logs.enumerated()), id: \.offset) { idx, line in
                                Text(line)
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(Color(hex: 0xE2E8F0).opacity(0.88))
                                    .textSelection(.enabled)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .id(idx)
                            }
                        }
                    }
                    .frame(height: 200)
                    .padding(10)
                    .background(Color(hex: 0x07090D))
                    .clipShape(RoundedRectangle(cornerRadius: DS.smallRadius, style: .continuous))
                    .onAppear {
                        if controller.logs.count > 0 { proxy.scrollTo(controller.logs.count - 1, anchor: .bottom) }
                    }
                    .onChange(of: controller.logs.count) { count in
                        if count > 0 {
                            withAnimation(.easeOut(duration: 0.15)) {
                                proxy.scrollTo(count - 1, anchor: .bottom)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
            .transition(.opacity)
        }
    }

    // MARK: Bottom primary action (thumb zone)

    private var streamActionBar: some View {
        let streaming = controller.isStreamingToNinebot
        return Button {
            controller.toggleNinebotStreaming()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: streaming ? "stop.fill" : "play.fill")
                    .font(.body.weight(.bold))
                Text(streaming ? "停止投屏" : "开始投屏到\(controller.dashboardModel.shortActionTitle)")
                    .font(.headline)
            }
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(streaming ? DS.red : DS.cyan)
            .foregroundStyle(streaming ? Color.white : DS.onCyan)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .shadow(color: (streaming ? DS.red : DS.cyan).opacity(0.25), radius: 16, y: 6)
        }
        .buttonStyle(PressableButtonStyle())
        .animation(.easeInOut(duration: 0.2), value: streaming)
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 8)
        .background(
            LinearGradient(
                stops: [
                    .init(color: DS.bg.opacity(0), location: 0),
                    .init(color: DS.bg, location: 0.3),
                    .init(color: DS.bg, location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
        )
    }

    // MARK: Source badge

    private var sourceBadgeTitle: String {
        if controller.isDemoMode { return "模拟骑行" }
        if controller.activeTelemetrySource == .externalController && controller.controllerState.isConnected {
            return controller.externalControllerConfig.kind.shortBadge
        }
        if controller.activeTelemetrySource == .vehicleBLE && controller.bleState.isConnected {
            return "车辆蓝牙"
        }
        return "手机定位"
    }

    private var sourceBadgeColor: Color {
        if controller.isDemoMode { return DS.purple }
        if controller.activeTelemetrySource == .externalController && controller.controllerState.isConnected {
            return DS.cyan
        }
        if controller.activeTelemetrySource == .vehicleBLE && controller.bleState.isConnected {
            return DS.cyan
        }
        return DS.green
    }
}

// MARK: - Reusable components

private struct SectionHeader<Trailing: View>: View {
    let title: String
    let trailing: Trailing

    init(title: String, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.trailing = trailing()
    }

    var body: some View {
        HStack {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(DS.textSecondary)
                .tracking(0.5)
            Spacer()
            trailing
        }
        .padding(.horizontal, 4)
        .padding(.top, 10)
        .padding(.bottom, 2)
    }
}

extension SectionHeader where Trailing == EmptyView {
    init(title: String) {
        self.init(title: title) { EmptyView() }
    }
}

private struct GroupCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DS.surface)
        .clipShape(RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous)
                .stroke(DS.border, lineWidth: 1)
        )
    }
}

private struct RowDivider: View {
    var inset: CGFloat = 64

    var body: some View {
        Rectangle()
            .fill(DS.separator)
            .frame(height: 1)
            .padding(.leading, inset)
    }
}

private struct IconTile: View {
    let systemName: String
    let tint: Color
    var size: CGFloat = 34

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.46, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.16))
            .clipShape(RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
    }
}

private struct StatusDot: View {
    let color: Color
    var size: CGFloat = 8

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .padding(3)
            .background(Circle().fill(color.opacity(0.18)))
            .animation(.easeInOut(duration: 0.25), value: color)
    }
}

private struct PillLabel: View {
    let text: String
    let color: Color
    var monospaced: Bool = false

    var body: some View {
        Text(text)
            .font(monospaced ? .caption2.weight(.semibold).monospacedDigit() : .caption2.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .foregroundStyle(color)
            .background(color.opacity(0.16))
            .clipShape(Capsule())
    }
}

private struct OverlayBadge: View {
    let text: String
    var dotColor: Color? = nil

    var body: some View {
        HStack(spacing: 5) {
            if let dotColor {
                Circle().fill(dotColor).frame(width: 6, height: 6)
            }
            Text(text)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.white.opacity(0.92))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(Color.black.opacity(0.55))
        .clipShape(Capsule())
    }
}

private struct PillButton: View {
    let title: String
    var color: Color = DS.cyan
    var filled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .padding(.horizontal, 14)
                .frame(minWidth: 64, minHeight: 32)
                .foregroundStyle(filled ? (color == DS.red ? Color.white : DS.onCyan) : color)
                .background(filled ? color : Color.clear)
                .clipShape(Capsule())
                .overlay(
                    Capsule().stroke(filled ? Color.clear : color.opacity(0.55), lineWidth: 1)
                )
        }
        .buttonStyle(PressableButtonStyle())
    }
}

private struct SecondaryButton: View {
    let title: String
    var icon: String? = nil
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon {
                    Image(systemName: icon)
                }
                Text(title)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(color)
            .frame(maxWidth: .infinity, minHeight: 40)
            .overlay(
                RoundedRectangle(cornerRadius: DS.smallRadius, style: .continuous)
                    .stroke(color.opacity(0.45), lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
    }
}

private struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.75 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Standard list row: icon tile, title (+ badge), status subtitle and trailing accessory.
private struct ListRow<Trailing: View>: View {
    let title: String
    var subtitle: String? = nil
    var subtitleColor: Color = DS.textSecondary
    var subtitleLineLimit: Int = 2
    let icon: String
    let tint: Color
    var badge: String? = nil
    var badgeColor: Color = DS.cyan
    var showChevron: Bool = true
    var action: (() -> Void)? = nil
    let trailing: Trailing

    init(
        title: String,
        subtitle: String? = nil,
        subtitleColor: Color = DS.textSecondary,
        subtitleLineLimit: Int = 2,
        icon: String,
        tint: Color,
        badge: String? = nil,
        badgeColor: Color = DS.cyan,
        showChevron: Bool = true,
        action: (() -> Void)? = nil,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.subtitleColor = subtitleColor
        self.subtitleLineLimit = subtitleLineLimit
        self.icon = icon
        self.tint = tint
        self.badge = badge
        self.badgeColor = badgeColor
        self.showChevron = showChevron
        self.action = action
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 14) {
            IconTile(systemName: icon, tint: tint)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(DS.textPrimary)
                        .lineLimit(1)
                    if let badge {
                        PillLabel(text: badge, color: badgeColor)
                    }
                }
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.footnote)
                        .foregroundStyle(subtitleColor)
                        .lineLimit(subtitleLineLimit)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 4)
            trailing
            if Trailing.self == EmptyView.self && showChevron && action != nil {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(DS.textTertiary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: 60)
        .contentShape(Rectangle())
        .onTapGesture { action?() }
    }
}

extension ListRow where Trailing == EmptyView {
    init(
        title: String,
        subtitle: String? = nil,
        subtitleColor: Color = DS.textSecondary,
        subtitleLineLimit: Int = 2,
        icon: String,
        tint: Color,
        badge: String? = nil,
        badgeColor: Color = DS.cyan,
        showChevron: Bool = true,
        action: (() -> Void)? = nil
    ) {
        self.init(
            title: title,
            subtitle: subtitle,
            subtitleColor: subtitleColor,
            subtitleLineLimit: subtitleLineLimit,
            icon: icon,
            tint: tint,
            badge: badge,
            badgeColor: badgeColor,
            showChevron: showChevron,
            action: action
        ) { EmptyView() }
    }
}

private struct SwitchRow: View {
    let title: String
    var subtitle: String? = nil
    let icon: String
    let tint: Color
    var accent: Color = DS.cyan
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 14) {
            IconTile(systemName: icon, tint: tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(DS.textPrimary)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.footnote)
                        .foregroundStyle(DS.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 4)
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(accent)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(minHeight: 60)
    }
}

private struct MetricTile: View {
    let label: String
    let value: String
    var unit: String? = nil
    var accent: Color = DS.textPrimary

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption)
                .foregroundStyle(DS.textSecondary)
            HStack(alignment: .lastTextBaseline, spacing: 3) {
                Text(value)
                    .font(.title3.weight(.bold).monospacedDigit())
                    .foregroundStyle(accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if let unit {
                    Text(unit)
                        .font(.caption2)
                        .foregroundStyle(DS.textSecondary)
                        .lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(DS.surface)
        .clipShape(RoundedRectangle(cornerRadius: DS.innerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DS.innerRadius, style: .continuous)
                .stroke(DS.border, lineWidth: 1)
        )
    }
}

private struct AlertCard: View {
    let icon: String
    let color: Color
    let title: String
    let message: String
    var actionTitle: String? = nil
    var actionIcon: String? = nil
    var actionForeground: Color = .black
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: icon)
                    .font(.body)
                    .foregroundStyle(color)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(color)
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(DS.textPrimary.opacity(0.86))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if let actionTitle, let action {
                Button(action: action) {
                    HStack(spacing: 6) {
                        if let actionIcon { Image(systemName: actionIcon) }
                        Text(actionTitle)
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 42)
                    .background(color)
                    .foregroundStyle(actionForeground)
                    .clipShape(RoundedRectangle(cornerRadius: DS.smallRadius, style: .continuous))
                }
                .buttonStyle(PressableButtonStyle())
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(color.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous)
                .stroke(color.opacity(0.4), lineWidth: 1)
        )
    }
}

// MARK: - Theme strip

private struct ThemeStrip: View {
    let selected: DashboardTheme
    let onSelect: (DashboardTheme) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(DashboardTheme.allCases.enumerated()), id: \.element) { idx, theme in
                        ThemeCard(index: idx + 1, theme: theme, isSelected: theme == selected) {
                            withAnimation(.easeInOut(duration: 0.18)) { onSelect(theme) }
                        }
                        .id(theme)
                    }
                }
                .padding(.vertical, 1)
                .padding(.horizontal, 16)
            }
            .padding(.horizontal, -16)
            .onAppear {
                proxy.scrollTo(selected, anchor: .center)
            }
        }
    }
}

private struct ThemeCard: View {
    let index: Int
    let theme: DashboardTheme
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    if theme.isCommunity {
                        Text("社区")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(DS.purple)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1.5)
                            .background(DS.purple.opacity(0.16))
                            .clipShape(Capsule())
                    } else {
                        Text(String(format: "%02d", index))
                            .font(.caption2.monospaced())
                            .foregroundStyle(isSelected ? DS.cyan : DS.textTertiary)
                    }
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .font(.footnote)
                        .foregroundStyle(DS.cyan)
                        .opacity(isSelected ? 1 : 0)
                }
                Text(theme.displayName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isSelected ? DS.cyan : DS.textPrimary)
                    .lineLimit(1)
                Text(theme.shortTag)
                    .font(.caption)
                    .foregroundStyle(DS.textSecondary)
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .frame(width: 132, alignment: .leading)
            .background(isSelected ? DS.cyan.opacity(0.10) : DS.surface)
            .clipShape(RoundedRectangle(cornerRadius: DS.innerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DS.innerRadius, style: .continuous)
                    .stroke(isSelected ? DS.cyan : DS.border, lineWidth: isSelected ? 1.5 : 1)
            )
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Preview canvas

private struct LiveDashboardPreviewCanvas: View {
    @ObservedObject var store: DashboardPreviewStore

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: DS.innerRadius, style: .continuous)
                .fill(Color.black)
            if let img = store.image {
                Image(decorative: img, scale: 1.0)
                    .resizable()
                    .aspectRatio(848.0 / 480.0, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: DS.innerRadius, style: .continuous))
            } else {
                ProgressView()
                    .tint(DS.cyan)
            }
        }
    }
}

private struct ShareableURL: Identifiable, Equatable {
    let url: URL
    var id: String { url.path }
}

private struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    let onComplete: () -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        controller.completionWithItemsHandler = { _, _, _, _ in
            DispatchQueue.main.async {
                onComplete()
            }
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

// MARK: - Welcome notice

private struct WelcomeNoticeOverlay: View {
    let onConfirm: () -> Void

    private let steps: [(number: String, title: String, detail: String)] = [
        ("1", "连接仪表 Wi-Fi", "手机先连上九号仪表发出的 Wi-Fi 热点。"),
        ("2", "先打开 NinebotDash", "保持官方「九号出行」处于完全关闭状态，先打开本 App。"),
        ("3", "打开九号出行进投屏", "再打开「九号出行」进入仪表投屏，等待仪表屏幕出现画面。"),
        ("4", "划掉九号出行并投屏", "仪表出画后，立即在后台彻底划掉「九号出行」，切回本 App 点击「开始投屏」。")
    ]

    var body: some View {
        ZStack {
            Color.black.opacity(0.72)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        IconTile(systemName: "checkmark.shield.fill", tint: DS.cyan, size: 40)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("欢迎使用 NinebotDash")
                                .font(.headline.weight(.bold))
                                .foregroundStyle(DS.textPrimary)
                            Text("开源免费，首次使用请花 30 秒看完")
                                .font(.footnote)
                                .foregroundStyle(DS.textSecondary)
                        }
                    }

                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.subheadline)
                            .foregroundStyle(DS.amber)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("免费声明，谨防被骗")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(DS.amber)
                            Text("本软件完全免费开源，不收取任何费用！如您通过付费购买或他人倒卖渠道获取，请提高警惕谨防被骗。")
                                .font(.footnote)
                                .foregroundStyle(DS.textPrimary.opacity(0.9))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(DS.amber.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: DS.innerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: DS.innerRadius, style: .continuous)
                            .stroke(DS.amber.opacity(0.4), lineWidth: 1)
                    )

                    Text("推荐投屏步骤")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(DS.textPrimary)

                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(steps, id: \.number) { step in
                            HStack(alignment: .top, spacing: 12) {
                                Text(step.number)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(DS.cyan)
                                    .frame(width: 24, height: 24)
                                    .background(DS.cyan.opacity(0.16))
                                    .clipShape(Circle())

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(step.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(DS.textPrimary)
                                    Text(step.detail)
                                        .font(.footnote)
                                        .foregroundStyle(DS.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                    }

                    Text("模拟骑行默认关闭，如需在家预览仪表效果，可在首页「工具」中开启。")
                        .font(.caption)
                        .foregroundStyle(DS.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)

                    Button(action: onConfirm) {
                        Text("我已知晓，开始使用")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(DS.cyan)
                            .foregroundStyle(DS.onCyan)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(PressableButtonStyle())
                }
                .padding(20)
                .background(DS.surface)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(DS.border, lineWidth: 1)
                )
                .padding(.horizontal, 20)
                .padding(.vertical, 36)
            }
            .scrollIndicators(.hidden)
        }
    }
}

// MARK: - Settings

/// Native grouped `Form` with system-style colored icon tiles.
private struct SettingsLabel: View {
    let title: String
    var subtitle: String? = nil
    let icon: String
    let tint: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 29, height: 29)
                .background(tint)
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .foregroundStyle(.primary)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

private struct SettingsNavRow: View {
    let title: String
    var subtitle: String? = nil
    let icon: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                SettingsLabel(title: title, subtitle: subtitle, icon: icon, tint: tint)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .tint(.primary)
    }
}

private struct SettingsSheet: View {
    @Environment(\.openURL) private var openURL
    @ObservedObject var controller: DashboardController
    let onOpenBLESettings: () -> Void
    let onOpenControllerSettings: () -> Void
    let onOpenBatterySettings: () -> Void
    let onOpenNavigationSettings: () -> Void
    let onOpenWelcomeNotice: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("功能") {
                    SettingsNavRow(
                        title: "高德骑行导航",
                        subtitle: controller.amapKeyConfigured
                            ? "已配置 Key，\(controller.navTravelMode.displayName)"
                            : "尚未配置高德 Key",
                        icon: "location.north.line.fill",
                        tint: Color(hex: 0x0EA5E9),
                        action: onOpenNavigationSettings
                    )
                    SettingsNavRow(
                        title: "电量与电压",
                        subtitle: controller.resolvedBattery.summaryText,
                        icon: "battery.75percent",
                        tint: Color(hex: 0x10B981),
                        action: onOpenBatterySettings
                    )
                    SettingsNavRow(
                        title: "九号车辆蓝牙",
                        subtitle: controller.hasValidBLECredentials
                            ? "已导入凭证，\(controller.bleState.statusText)"
                            : "车辆 SN、离线凭证与车型",
                        icon: "antenna.radiowaves.left.and.right",
                        tint: Color(hex: 0x3B82F6),
                        action: onOpenBLESettings
                    )
                    SettingsNavRow(
                        title: "外接控制器",
                        subtitle: controller.externalControllerConfig.enabled
                            ? "\(controller.externalControllerConfig.kind.displayName)，\(controller.controllerState.statusText)"
                            : "未启用（可与九号蓝牙同时连接）",
                        icon: "cpu",
                        tint: Color(hex: 0x8B5CF6),
                        action: onOpenControllerSettings
                    )
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("仪表尺寸")
                        Picker("仪表尺寸", selection: $controller.dashboardModel) {
                            ForEach(NinebotDashboardModel.allCases) { model in
                                Text(model.shortBadge).tag(model)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        Text(controller.dashboardModel.specSummary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 4)

                    HStack {
                        Text("仪表地址")
                        Spacer()
                        TextField(controller.dashboardModel.defaultIP, text: $controller.targetIP)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.decimalPad)
                            .font(.body.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("画面帧率")
                        Picker("画面帧率", selection: $controller.targetFps) {
                            Text("12").tag(12)
                            Text("15").tag(15)
                            Text("20").tag(20)
                            Text("25").tag(25)
                            Text("30").tag(30)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        Text(fpsHint)
                            .font(.caption)
                            .foregroundStyle(controller.targetFps > 15 ? Color.orange : Color.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 4)

                    Toggle(isOn: $controller.keepAliveEnabled) {
                        SettingsLabel(title: "锁屏后台保活", subtitle: "息屏装兜骑行时保持仪表画面不断连", icon: "lock.iphone", tint: Color(hex: 0x0EA5E9))
                    }
                    if controller.hasEverConnectedBLE {
                        Toggle(isOn: $controller.autoConnectAndCastOnDashboardWiFi) {
                            SettingsLabel(
                                title: "连上仪表 Wi-Fi 自动投屏",
                                subtitle: "需已保存有效蓝牙凭证；确认车辆在线后自动连蓝牙并开播（防家用路由误触）",
                                icon: "play.circle.fill",
                                tint: Color(hex: 0x10B981)
                            )
                        }
                        if let detected = controller.detectedDashboardWiFi {
                            LabeledContent("已检测到仪表 Wi-Fi", value: detected.gatewayIP)
                                .font(.caption.monospacedDigit())
                        }
                    }
                    Toggle(isOn: $controller.antiPreemptKeepalive) {
                        SettingsLabel(title: "防官方投屏抢屏", subtitle: "停车时保持画面持续刷新，避免后台「九号出行」抢回画面", icon: "shield.lefthalf.filled", tint: Color(hex: 0xF59E0B))
                    }
                } header: {
                    Text("仪表与投屏")
                }

                Section("测速与表盘") {
                    Toggle(isOn: $controller.preferBLETelemetry) {
                        SettingsLabel(title: "优先使用车辆蓝牙数据", subtitle: "连上车辆蓝牙后，用车辆车速与电量替代手机测速", icon: "antenna.radiowaves.left.and.right", tint: Color(hex: 0x3B82F6))
                    }
                    Toggle(isOn: $controller.imuFusionEnabled) {
                        SettingsLabel(title: "车速灵敏度优化", subtitle: "融合手机惯导，让起步、刹车时车速更跟手（推荐）", icon: "gyroscope", tint: Color(hex: 0x06B6D4))
                    }
                    if controller.imuFusionEnabled {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("加速跟手度")
                            Picker("加速跟手度", selection: $controller.gpsLagCompensationSec) {
                                Text("轻度").tag(0.8)
                                Text("标准").tag(1.4)
                                Text("激进").tag(2.0)
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()
                        }
                        .padding(.vertical, 4)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("速度表满刻度（km/h）")
                        Picker("速度表满刻度", selection: $controller.maxScaleKmh) {
                            Text("60").tag(60.0)
                            Text("80").tag(80.0)
                            Text("100").tag(100.0)
                            Text("120").tag(120.0)
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                    }
                    .padding(.vertical, 4)
                }

                Section("网页预览服务") {
                    HStack {
                        Text("服务端口")
                        Spacer()
                        TextField("9888", value: $controller.httpPort, format: .number.grouping(.never))
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.numberPad)
                            .font(.body.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Button("应用端口并重启预览服务") {
                        controller.startPreviewServer()
                    }
                }

                Section("关于") {
                    LabeledContent("版本", value: controller.appVersionLabel)
                    Button {
                        if controller.isUpdateAvailable {
                            let target = AppUpdateChecker.sanitizedReleaseURL(controller.latestReleaseInfo?.releaseURL)
                            if let url = URL(string: target) { openURL(url) }
                        } else {
                            controller.checkForUpdates(manual: true)
                        }
                    } label: {
                        HStack {
                            SettingsLabel(
                                title: controller.isUpdateAvailable ? "下载新版本" : "检查更新",
                                subtitle: controller.updateStatusText,
                                icon: "arrow.triangle.2.circlepath",
                                tint: Color(hex: 0x0EA5E9)
                            )
                            Spacer()
                            if controller.isCheckingForUpdates {
                                ProgressView()
                            }
                        }
                    }
                    .tint(.primary)
                    .disabled(controller.isCheckingForUpdates)

                    SettingsNavRow(title: "GitHub 发布页", icon: "arrow.up.right.square", tint: Color(hex: 0x6B7280)) {
                        let target = AppUpdateChecker.sanitizedReleaseURL(controller.latestReleaseInfo?.releaseURL)
                        if let url = URL(string: target) { openURL(url) }
                    }
                    SettingsNavRow(title: "免费声明与使用步骤", icon: "info.circle", tint: Color(hex: 0xF59E0B), action: onOpenWelcomeNotice)
                    LabeledContent("本机地址", value: controller.localIP)
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .tint(DS.cyan)
    }

    private var fpsHint: String {
        if controller.targetFps > 15 {
            return "高于 15 FPS 会明显增加仪表画面与车速显示延迟，建议切回 15。"
        }
        switch controller.dashboardModel {
        case .fourThreeInch: return "4.3 寸仪表最高自动限制为 10 FPS。"
        case .sevenInch: return "7 寸仪表最高自动限制为 25 FPS，画面自动等比适配。"
        default: return "推荐 15 FPS，延迟最低。"
        }
    }
}
#endif
