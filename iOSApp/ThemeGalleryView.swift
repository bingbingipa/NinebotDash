#if os(iOS)
import CoreGraphics
import SwiftUI

#if canImport(NinebotDashCore)
import NinebotDashCore
#endif

private enum GalleryCategory: String, CaseIterable, Identifiable {
    case all = "all"
    case official = "official"
    case community = "community"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "全部"
        case .official: return "官方"
        case .community: return "社区"
        }
    }
}

private enum GalleryPreviewScenario: String, CaseIterable, Identifiable {
    case blePower = "ble"
    case gpsOnly = "gps"
    case navigation = "nav"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .blePower: return "实车功率"
        case .gpsOnly: return "纯手机测速"
        case .navigation: return "高德导航"
        }
    }

    func makeSnapshot() -> TelemetrySnapshot {
        let now = Date()
        switch self {
        case .blePower:
            return TelemetrySnapshot(
                speedKmh: 48.2, maxSpeedKmh: 64.5, avgSpeedKmh: 36.8, tripDistanceKm: 12.64,
                tripDurationSec: 1245, altitudeMeters: 42, headingDegrees: 128, gpsAccuracyMeters: 3.2,
                hasGPSFix: true, longitudinalG: 0.34,
                telemetrySource: .vehicleBLE, vehiclePowerWatts: 1480, peakPowerWatts: 2850,
                peakRegenWatts: -720, vehicleBatteryPercent: 84, vehicleRangeKm: 61.2,
                vehicleMainPowerOn: true, bleConnected: true, batteryLevel: 0.84,
                speedHistory: [12, 22, 31, 38, 44, 48, 52, 49, 46, 48.2],
                timestamp: now, isSimulated: false, dashboardConnected: true, maxScaleKmh: 80,
                tirePressure: .samplePreview
            )
        case .gpsOnly:
            return TelemetrySnapshot(
                speedKmh: 52.4, maxSpeedKmh: 61.8, avgSpeedKmh: 35.4, tripDistanceKm: 8.42,
                tripDurationSec: 856, altitudeMeters: 118, headingDegrees: 215, gpsAccuracyMeters: 4.2,
                hasGPSFix: true, longitudinalG: 0.36,
                telemetrySource: .gpsIMU, vehiclePowerWatts: nil, peakPowerWatts: 0,
                peakRegenWatts: 0, vehicleBatteryPercent: nil, vehicleRangeKm: nil,
                vehicleMainPowerOn: nil, bleConnected: false, batteryLevel: 0.88,
                speedHistory: [18, 26, 35, 42, 49, 55, 51, 52.4],
                timestamp: now, isSimulated: false, dashboardConnected: true, maxScaleKmh: 80
            )
        case .navigation:
            let nav = NavigationHUDState(
                status: .navigating,
                travelMode: .electrobike,
                destinationName: "王府井步行街",
                maneuver: .left,
                nextTurnDistanceMeters: 120.0,
                nextRoadName: "阜荣街辅路",
                remainingDistanceMeters: 6400.0,
                remainingDurationSeconds: 1180.0,
                mapHeadingDeg: 311.0,
                upcomingPoints: [
                    NavigationMapPoint(x: 0.0, y: 0.0),
                    NavigationMapPoint(x: 0.0, y: -56.0),
                    NavigationMapPoint(x: -58.0, y: -56.0)
                ],
                passedPoints: [
                    NavigationMapPoint(x: 0.0, y: 52.0),
                    NavigationMapPoint(x: 0.0, y: 0.0)
                ],
                hasNextTurnPoint: true,
                nextTurnX: 0.0,
                nextTurnY: -56.0,
                simpleMode: false
            )
            return TelemetrySnapshot(
                speedKmh: 43.2, maxSpeedKmh: 62.4, avgSpeedKmh: 34.8, tripDistanceKm: 6.84,
                tripDurationSec: 720, altitudeMeters: 44, headingDegrees: 311, gpsAccuracyMeters: 3.4,
                hasGPSFix: true, longitudinalG: 0.24,
                telemetrySource: .vehicleBLE, vehiclePowerWatts: 1620, peakPowerWatts: 2940,
                peakRegenWatts: -640, vehicleBatteryPercent: 84, vehicleRangeKm: 56.4,
                vehicleMainPowerOn: true, bleConnected: true, batteryLevel: 0.86,
                speedHistory: [18, 24, 30, 34, 39, 44, 41, 43.2],
                timestamp: now, isSimulated: false, dashboardConnected: true, maxScaleKmh: 80,
                navigation: nav, tirePressure: .samplePreview
            )
        }
    }
}

private enum GalleryPreviewScreen: String, CaseIterable, Identifiable {
    case fiveInch = "5inch"
    case fourThreeInch = "4.3inch"
    case sevenInch = "7inch"
    case zeehoClean = "clean_full"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fiveInch: return "张雪 500RR 5\""
        case .fourThreeInch: return "500RR 兼容预览"
        case .sevenInch: return "500RR 宽屏兼容预览"
        case .zeehoClean: return "其他仪表预览"
        }
    }

    var profile: DashScreenProfile {
        switch self {
        case .fiveInch: return .fiveInch
        case .fourThreeInch: return .fourThreeInch
        case .sevenInch: return .sevenInch
        case .zeehoClean: return .cleanFullScreen
        }
    }

    static func from(model: NinebotDashboardModel) -> GalleryPreviewScreen {
        switch model {
        case .fiveInch: return .fiveInch
        case .fourThreeInch: return .fourThreeInch
        case .sevenInch: return .sevenInch
        }
    }
}

private final class ThemeGalleryPreviewEngine: ObservableObject {
    @Published var previewImage: CGImage?
    private let queue = DispatchQueue(label: "NinebotDash.themeGalleryPreview", qos: .userInitiated)
    private let renderer = DashboardRenderer()
    private var requestID: UInt64 = 0

    func render(
        theme: DashboardTheme,
        scenario: GalleryPreviewScenario,
        screen: GalleryPreviewScreen,
        keepoutGuides: Bool
    ) {
        requestID &+= 1
        let currentID = requestID
        let snapshot = scenario.makeSnapshot()
        let profile = screen.profile

        queue.async { [weak self] in
            guard let self else { return }
            guard let pb = self.renderer.renderPixelBuffer(
                snapshot: snapshot,
                theme: theme,
                screenProfile: profile,
                drawKeepoutGuides: keepoutGuides
            ),
                  let cg = self.renderer.makeCGImage(from: pb) else {
                return
            }
            DispatchQueue.main.async {
                guard self.requestID == currentID else { return }
                self.previewImage = cg
            }
        }
    }
}

struct ThemeGalleryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @ObservedObject var controller: DashboardController

    @StateObject private var previewEngine = ThemeGalleryPreviewEngine()
    @State private var inspectedTheme: DashboardTheme
    @State private var selectedCategory: GalleryCategory = .all
    @State private var previewScenario: GalleryPreviewScenario = .blePower
    @State private var previewScreen: GalleryPreviewScreen
    @State private var showKeepoutGuides: Bool = false

    init(controller: DashboardController) {
        self.controller = controller
        _inspectedTheme = State(initialValue: controller.selectedTheme)
        _previewScreen = State(initialValue: GalleryPreviewScreen.from(model: controller.dashboardModel))
    }

    private var filteredThemes: [DashboardTheme] {
        switch selectedCategory {
        case .all: return DashboardTheme.allCases
        case .official: return DashboardTheme.officialThemes
        case .community: return DashboardTheme.communityThemes
        }
    }

    private var previewAspectRatio: CGFloat {
        let p = previewScreen.profile
        return CGFloat(p.width / max(1.0, p.height))
    }

    private var isInspectedCompatibleWithCurrentModel: Bool {
        inspectedTheme.compatibility.supports(model: controller.dashboardModel)
    }

    private var isInspectedCompatibleWithPreviewScreen: Bool {
        previewScreen.profile.isCoveredBy(inspectedTheme.compatibility)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    previewStageCard
                    categoryFilterBar
                    if filteredThemes.isEmpty {
                        communityEmptyStateCard
                    } else {
                        LazyVStack(spacing: 10) {
                            ForEach(filteredThemes) { theme in
                                GalleryThemeRowCard(
                                    theme: theme,
                                    isInspected: theme == inspectedTheme,
                                    isActive: theme == controller.selectedTheme,
                                    currentModel: controller.dashboardModel
                                ) {
                                    withAnimation(.easeInOut(duration: 0.16)) {
                                        inspectedTheme = theme
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)
            .background(DS.bg.ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) {
                bottomApplyBar
            }
            .navigationTitle("仪表主题画廊")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DS.bg, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .onAppear {
                triggerPreviewRender()
            }
            .onChange(of: inspectedTheme) { _ in triggerPreviewRender() }
            .onChange(of: previewScenario) { _ in triggerPreviewRender() }
            .onChange(of: previewScreen) { _ in triggerPreviewRender() }
            .onChange(of: showKeepoutGuides) { _ in triggerPreviewRender() }
        }
        .tint(DS.cyan)
    }

    private func triggerPreviewRender() {
        previewEngine.render(
            theme: inspectedTheme,
            scenario: previewScenario,
            screen: previewScreen,
            keepoutGuides: showKeepoutGuides
        )
    }

    // MARK: - Live Preview & Detail Stage

    private var previewStageCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: DS.innerRadius, style: .continuous)
                    .fill(Color.black)
                    .aspectRatio(previewAspectRatio, contentMode: .fit)
                    .overlay {
                        if let cg = previewEngine.previewImage {
                            Image(decorative: cg, scale: 1.0)
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: DS.innerRadius, style: .continuous))
                        } else {
                            ProgressView().tint(DS.cyan)
                        }
                    }

                HStack(spacing: 6) {
                    GalleryOverlayChip(
                        text: previewScreen.title,
                        dotColor: isInspectedCompatibleWithPreviewScreen ? DS.green : DS.amber
                    )
                    if !isInspectedCompatibleWithPreviewScreen {
                        GalleryOverlayChip(text: "未声明适配此屏", dotColor: DS.amber)
                    }
                    Spacer()
                    Button {
                        showKeepoutGuides.toggle()
                    } label: {
                        GalleryOverlayChip(
                            text: showKeepoutGuides ? "避让框：开" : "避让框",
                            dotColor: showKeepoutGuides ? DS.red : DS.textTertiary
                        )
                    }
                }
                .padding(8)
            }

            // Interactive preview controls (Telemetry Mode + Screen Profile)
            VStack(spacing: 8) {
                GallerySegmentedBar(
                    options: GalleryPreviewScenario.allCases.map { ($0, $0.title) },
                    selected: previewScenario,
                    onSelect: { previewScenario = $0 }
                )
                GallerySegmentedBar(
                    options: GalleryPreviewScreen.allCases.map { ($0, $0.title) },
                    selected: previewScreen,
                    onSelect: { previewScreen = $0 }
                )
            }

            Divider().overlay(DS.separator)

            // Theme Detail Metadata
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .center, spacing: 8) {
                    Text(inspectedTheme.displayName)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(DS.textPrimary)
                    GalleryBadge(
                        text: inspectedTheme.tier.displayName,
                        color: inspectedTheme.isCommunity ? DS.purple : DS.cyan
                    )
                    if inspectedTheme == controller.selectedTheme {
                        GalleryBadge(text: "使用中", color: DS.green)
                    }
                    Spacer(minLength: 0)
                }

                // Author attribution + GitHub link
                HStack(spacing: 8) {
                    Label("作者：\(inspectedTheme.author)", systemImage: "person.crop.circle")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(DS.textSecondary)
                    if let urlStr = inspectedTheme.authorURL,
                       urlStr.hasPrefix("https://github.com/"),
                       let url = URL(string: urlStr) {
                        Button {
                            openURL(url)
                        } label: {
                            HStack(spacing: 3) {
                                Text("GitHub")
                                Image(systemName: "arrow.up.right")
                                    .font(.caption2.weight(.bold))
                            }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(DS.cyan)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(DS.cyan.opacity(0.14))
                            .clipShape(Capsule())
                        }
                    }
                    Spacer()
                }

                // Full rich theme description
                Text(inspectedTheme.themeDescription)
                    .font(.footnote)
                    .foregroundStyle(DS.textPrimary.opacity(0.9))
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                // Explicit Brand & Screen Compatibility matrix
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .top, spacing: 6) {
                        Text("适配品牌")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(DS.textTertiary)
                            .frame(width: 52, alignment: .leading)
                            .padding(.top, 2)
                        GalleryWrapTags(tags: brandDetailTags(for: inspectedTheme))
                    }
                    HStack(alignment: .top, spacing: 6) {
                        Text("适配尺寸")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(DS.textTertiary)
                            .frame(width: 52, alignment: .leading)
                            .padding(.top, 2)
                        GalleryWrapTags(tags: screenDetailTags(for: inspectedTheme))
                    }
                    HStack(alignment: .top, spacing: 6) {
                        Text("特性标签")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(DS.textTertiary)
                            .frame(width: 52, alignment: .leading)
                            .padding(.top, 2)
                        GalleryWrapTags(tags: capabilityDetailTags(for: inspectedTheme))
                    }
                }
                .padding(10)
                .background(DS.bg.opacity(0.7))
                .clipShape(RoundedRectangle(cornerRadius: DS.smallRadius, style: .continuous))

                if !isInspectedCompatibleWithCurrentModel {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(DS.amber)
                            .font(.caption)
                        Text("你当前设置为「\(controller.dashboardModel.displayName)」，该主题未声明适配此尺寸，切换后将使用兜底缩放。")
                            .font(.caption)
                            .foregroundStyle(DS.amber)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(12)
        .background(DS.surface)
        .clipShape(RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous)
                .stroke(DS.border, lineWidth: 1)
        )
    }

    private func brandDetailTags(for theme: DashboardTheme) -> [(String, Color)] {
        var tags: [(String, Color)] = theme.compatibility.brands.map { brand in
            (brand.badgeLabel, brand.isCastingSupported ? DS.green : DS.blue)
        }
        if theme.compatibility.supportsAllBrands {
            tags.append(("全品牌自适应", DS.cyan))
        }
        return tags
    }

    private func screenDetailTags(for theme: DashboardTheme) -> [(String, Color)] {
        var tags: [(String, Color)] = theme.compatibility.screens.map { sz in
            let isCurrent = sz == controller.dashboardModel.screenSize
            return (sz.displayName, isCurrent ? DS.cyan : DS.textSecondary)
        }
        if theme.compatibility.supportsAllScreens {
            tags.append(("全尺寸响应式", DS.green))
        }
        return tags
    }

    private func capabilityDetailTags(for theme: DashboardTheme) -> [(String, Color)] {
        var tags: [(String, Color)] = []
        if theme.capabilities.supportsNavigation {
            tags.append(("高德导航热插拔", DS.cyan))
        }
        if theme.isLightAppearance {
            tags.append(("强光浅色底", DS.amber))
        } else {
            tags.append(("深色座舱", DS.textSecondary))
        }
        if theme.isContinuousDynamic {
            tags.append(("常驻动效", DS.purple))
        }
        return tags
    }

    // MARK: - Category Filter

    private var categoryFilterBar: some View {
        let allCount = DashboardTheme.allCases.count
        let officialCount = DashboardTheme.officialThemes.count
        let communityCount = DashboardTheme.communityThemes.count
        return GallerySegmentedBar(
            options: [
                (.all, "全部 (\(allCount))"),
                (.official, "官方内置 (\(officialCount))"),
                (.community, "社区主题 (\(communityCount))")
            ],
            selected: selectedCategory,
            onSelect: { cat in
                withAnimation(.easeInOut(duration: 0.16)) {
                    selectedCategory = cat
                    if let first = filteredThemes.first, !filteredThemes.contains(inspectedTheme) {
                        inspectedTheme = first
                    }
                }
            }
        )
    }

    private var communityEmptyStateCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "sparkles.rectangle.stack")
                    .font(.title2)
                    .foregroundStyle(DS.purple)
                VStack(alignment: .leading, spacing: 2) {
                    Text("欢迎共创社区主题")
                        .font(.headline)
                        .foregroundStyle(DS.textPrimary)
                    Text("首批社区投稿仪表主题将随后续版本收录于此")
                        .font(.footnote)
                        .foregroundStyle(DS.textSecondary)
                }
            }
            Text("基于 FluxCluster 单文件矢量引擎，只需提交 1 个 Swift 主题文件即可自动同步 iOS / Android 双端并适配多尺寸及跨品牌车型。")
                .font(.footnote)
                .foregroundStyle(DS.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if let repoURL = URL(string: "https://github.com/zyfzsi/NinebotDash") {
                Button {
                    openURL(repoURL)
                } label: {
                    Label("前往 GitHub 了解投稿规范", systemImage: "arrow.up.right.square")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(DS.purple.opacity(0.18))
                        .foregroundStyle(DS.purple)
                        .clipShape(RoundedRectangle(cornerRadius: DS.smallRadius, style: .continuous))
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DS.surface)
        .clipShape(RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous)
                .stroke(DS.purple.opacity(0.35), lineWidth: 1)
        )
    }

    // MARK: - Bottom CTA

    private var bottomApplyBar: some View {
        let isAlreadyActive = inspectedTheme == controller.selectedTheme
        return Button {
            if !isAlreadyActive {
                controller.selectedTheme = inspectedTheme
            }
            dismiss()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: isAlreadyActive ? "checkmark.circle.fill" : "paintbrush.fill")
                    .font(.body.weight(.bold))
                Text(isAlreadyActive ? "当前已使用「\(inspectedTheme.displayName)」" : "切换为「\(inspectedTheme.displayName)」")
                    .font(.headline)
            }
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(isAlreadyActive ? DS.surfaceHigh : DS.cyan)
            .foregroundStyle(isAlreadyActive ? DS.textSecondary : DS.onCyan)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isAlreadyActive ? DS.border : Color.clear, lineWidth: 1)
            )
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(
            LinearGradient(
                stops: [
                    .init(color: DS.bg.opacity(0), location: 0),
                    .init(color: DS.bg, location: 0.35),
                    .init(color: DS.bg, location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
        )
    }
}

// MARK: - Gallery Subviews

private struct GalleryThemeRowCard: View {
    let theme: DashboardTheme
    let isInspected: Bool
    let isActive: Bool
    let currentModel: NinebotDashboardModel
    let onTap: () -> Void

    var body: some View {
        let compatible = theme.compatibility.supports(model: currentModel)
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 6) {
                    Text(theme.displayName)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(isInspected ? DS.cyan : DS.textPrimary)
                        .lineLimit(1)
                    GalleryBadge(
                        text: theme.tier.shortBadge,
                        color: theme.isCommunity ? DS.purple : DS.cyan
                    )
                    if theme.isLightAppearance {
                        GalleryBadge(text: "浅色", color: DS.amber)
                    }
                    if theme.isContinuousDynamic {
                        GalleryBadge(text: "动态", color: DS.purple)
                    }
                    Spacer(minLength: 4)
                    if isActive {
                        Label("使用中", systemImage: "checkmark.circle.fill")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(DS.green)
                    } else if isInspected {
                        Text("预览中")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(DS.cyan)
                    }
                }

                Text(theme.themeDescription)
                    .font(.caption)
                    .foregroundStyle(DS.textSecondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 8) {
                    Text("by \(theme.author)")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(DS.textTertiary)
                    Text("·")
                        .font(.caption2)
                        .foregroundStyle(DS.textTertiary)
                    Text(theme.compatibility.compactScreensSummary)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(compatible ? DS.textSecondary : DS.amber)
                    Spacer(minLength: 0)
                    Text(theme.compatibility.compactBrandsSummary)
                        .font(.caption2)
                        .foregroundStyle(DS.textTertiary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(isInspected ? DS.cyan.opacity(0.09) : DS.surface)
            .clipShape(RoundedRectangle(cornerRadius: DS.innerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DS.innerRadius, style: .continuous)
                    .stroke(isInspected ? DS.cyan : DS.border, lineWidth: isInspected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}

private struct GalleryBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 2.5)
            .background(color.opacity(0.15))
            .clipShape(Capsule())
    }
}

private struct GalleryOverlayChip: View {
    let text: String
    let dotColor: Color

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(dotColor)
                .frame(width: 6, height: 6)
            Text(text)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Color.white.opacity(0.92))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.black.opacity(0.62))
        .clipShape(Capsule())
    }
}

private struct GallerySegmentedBar<Value: Hashable>: View {
    let options: [(Value, String)]
    let selected: Value
    let onSelect: (Value) -> Void

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, pair in
                let isSel = pair.0 == selected
                Button {
                    onSelect(pair.0)
                } label: {
                    Text(pair.1)
                        .font(.caption.weight(isSel ? .semibold : .medium))
                        .foregroundStyle(isSel ? DS.cyan : DS.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .padding(.horizontal, 4)
                        .background(isSel ? DS.surfaceHigh : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(isSel ? DS.cyan.opacity(0.45) : Color.clear, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(DS.bg)
        .clipShape(RoundedRectangle(cornerRadius: DS.smallRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DS.smallRadius, style: .continuous)
                .stroke(DS.border, lineWidth: 1)
        )
    }
}

private struct GalleryWrapTags: View {
    let tags: [(String, Color)]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(Array(tags.enumerated()), id: \.offset) { _, item in
                    GalleryBadge(text: item.0, color: item.1)
                }
            }
        }
    }
}
#endif
