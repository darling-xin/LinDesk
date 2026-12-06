import SwiftUI
import Observation
#if canImport(UIKit)
import UIKit
#endif

/// 6 套极简克制主题配色（默认「薄荷青瓷」；每套仅使用单一主强调色 + 极简中性微染底色，保证 >= 4.5:1 对比度）
public enum ThemePalette: String, CaseIterable, Identifiable, Sendable {
    case mint
    case coral
    case sky
    case berry
    case sage
    case apricot

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .mint: return "薄荷青瓷"
        case .coral: return "蜜桃珊瑚"
        case .sky: return "海盐晴空"
        case .berry: return "樱花莓果"
        case .sage: return "鼠尾草茶"
        case .apricot: return "暖杏奶油"
        }
    }

    public var subtitle: String {
        switch self {
        case .mint: return "春城小清新绿"
        case .coral: return "鲜亮元气珊瑚"
        case .sky: return "通透晴空蔚蓝"
        case .berry: return "轻甜玫瑰莓粉"
        case .sage: return "温柔灰调茶绿"
        case .apricot: return "日晒暖阳奶油"
        }
    }

    public var swatchColor: Color {
        switch self {
        case .mint: return Color(hex: "#00A884")
        case .coral: return Color(hex: "#FF4D6D")
        case .sky: return Color(hex: "#0284C7")
        case .berry: return Color(hex: "#E11D74")
        case .sage: return Color(hex: "#4A7C59")
        case .apricot: return Color(hex: "#E07A16")
        }
    }

    public typealias RGBA = (CGFloat, CGFloat, CGFloat, CGFloat)

    public struct ModeTokens: Sendable {
        public let bg: RGBA
        public let card: RGBA
        public let raised: RGBA
        public let textPrimary: RGBA
        public let textSecondary: RGBA
        public let textMuted: RGBA
        public let accent: RGBA
        public let accentFill: RGBA
        public let onAccent: RGBA
        public let heroSurface: RGBA
        public let onHero: RGBA
    }

    public var lightTokens: ModeTokens {
        switch self {
        case .mint:
            return ModeTokens(
                bg: (0.957, 0.984, 0.973, 1.0),          // #F4FBF8
                card: (1.000, 1.000, 1.000, 1.0),        // #FFFFFF
                raised: (0.894, 0.965, 0.933, 1.0),      // #E4F6EE
                textPrimary: (0.063, 0.165, 0.141, 1.0), // #102A24
                textSecondary: (0.243, 0.361, 0.329, 1.0), // #3E5C54
                textMuted: (0.420, 0.525, 0.494, 1.0),   // #6B867E
                accent: (0.000, 0.529, 0.353, 1.0),      // #00875A
                accentFill: (0.000, 0.659, 0.518, 1.0),  // #00A884
                onAccent: (1.000, 1.000, 1.000, 1.0),    // #FFFFFF
                heroSurface: (0.000, 0.569, 0.427, 1.0), // #00916D
                onHero: (1.000, 1.000, 1.000, 1.0)       // #FFFFFF
            )
        case .coral:
            return ModeTokens(
                bg: (1.000, 0.969, 0.961, 1.0),          // #FFF7F5
                card: (1.000, 1.000, 1.000, 1.0),        // #FFFFFF
                raised: (1.000, 0.929, 0.910, 1.0),      // #FFEDE8
                textPrimary: (0.122, 0.078, 0.071, 1.0), // #1F1412
                textSecondary: (0.361, 0.278, 0.259, 1.0), // #5C4742
                textMuted: (0.490, 0.396, 0.373, 1.0),   // #7D655F
                accent: (0.831, 0.208, 0.110, 1.0),      // #D4351C
                accentFill: (0.918, 0.263, 0.369, 1.0),  // #EA435E
                onAccent: (1.000, 1.000, 1.000, 1.0),    // #FFFFFF
                heroSurface: (0.878, 0.235, 0.337, 1.0), // #E03C56
                onHero: (1.000, 1.000, 1.000, 1.0)       // #FFFFFF
            )
        case .sky:
            return ModeTokens(
                bg: (0.953, 0.973, 1.000, 1.0),          // #F3F8FF
                card: (1.000, 1.000, 1.000, 1.0),        // #FFFFFF
                raised: (0.898, 0.941, 1.000, 1.0),      // #E5F0FF
                textPrimary: (0.059, 0.102, 0.165, 1.0), // #0F1A2A
                textSecondary: (0.275, 0.337, 0.431, 1.0), // #46566E
                textMuted: (0.392, 0.459, 0.561, 1.0),   // #64758F
                accent: (0.000, 0.384, 0.878, 1.0),      // #0062E0
                accentFill: (0.008, 0.518, 0.780, 1.0),  // #0284C7
                onAccent: (1.000, 1.000, 1.000, 1.0),    // #FFFFFF
                heroSurface: (0.008, 0.459, 0.780, 1.0), // #0275C7
                onHero: (1.000, 1.000, 1.000, 1.0)       // #FFFFFF
            )
        case .berry:
            return ModeTokens(
                bg: (1.000, 0.961, 0.976, 1.0),          // #FFF5F9
                card: (1.000, 1.000, 1.000, 1.0),        // #FFFFFF
                raised: (0.992, 0.902, 0.941, 1.0),      // #FDE6F0
                textPrimary: (0.141, 0.067, 0.102, 1.0), // #24111A
                textSecondary: (0.380, 0.267, 0.322, 1.0), // #614452
                textMuted: (0.510, 0.384, 0.443, 1.0),   // #826271
                accent: (0.812, 0.106, 0.388, 1.0),      // #CF1B63
                accentFill: (0.812, 0.106, 0.388, 1.0),  // #CF1B63
                onAccent: (1.000, 1.000, 1.000, 1.0),    // #FFFFFF
                heroSurface: (0.812, 0.106, 0.388, 1.0), // #CF1B63
                onHero: (1.000, 1.000, 1.000, 1.0)       // #FFFFFF
            )
        case .sage:
            return ModeTokens(
                bg: (0.965, 0.973, 0.961, 1.0),          // #F6F8F5
                card: (1.000, 1.000, 1.000, 1.0),        // #FFFFFF
                raised: (0.910, 0.937, 0.902, 1.0),      // #E8EFE6
                textPrimary: (0.102, 0.141, 0.114, 1.0), // #1A241D
                textSecondary: (0.306, 0.369, 0.322, 1.0), // #4E5E52
                textMuted: (0.443, 0.506, 0.459, 1.0),   // #718175
                accent: (0.239, 0.420, 0.310, 1.0),      // #3D6B4F
                accentFill: (0.290, 0.486, 0.349, 1.0),  // #4A7C59
                onAccent: (1.000, 1.000, 1.000, 1.0),    // #FFFFFF
                heroSurface: (0.239, 0.420, 0.310, 1.0), // #3D6B4F
                onHero: (1.000, 1.000, 1.000, 1.0)       // #FFFFFF
            )
        case .apricot:
            return ModeTokens(
                bg: (1.000, 0.984, 0.949, 1.0),          // #FFFBF2
                card: (1.000, 1.000, 1.000, 1.0),        // #FFFFFF
                raised: (0.992, 0.941, 0.835, 1.0),      // #FDF0D5
                textPrimary: (0.149, 0.102, 0.055, 1.0), // #261A0E
                textSecondary: (0.400, 0.322, 0.243, 1.0), // #66523E
                textMuted: (0.525, 0.443, 0.361, 1.0),   // #86715C
                accent: (0.761, 0.333, 0.039, 1.0),      // #C2550A
                accentFill: (0.878, 0.478, 0.086, 1.0),  // #E07A16
                onAccent: (1.000, 1.000, 1.000, 1.0),    // #FFFFFF
                heroSurface: (0.824, 0.424, 0.059, 1.0), // #D26C0F
                onHero: (1.000, 1.000, 1.000, 1.0)       // #FFFFFF
            )
        }
    }

    public var darkTokens: ModeTokens {
        switch self {
        case .mint:
            return ModeTokens(
                bg: (0.039, 0.078, 0.063, 1.0),          // #0A1410
                card: (0.067, 0.125, 0.102, 1.0),        // #11201A
                raised: (0.098, 0.180, 0.145, 1.0),      // #192E25
                textPrimary: (0.910, 0.969, 0.941, 1.0), // #E8F7F0
                textSecondary: (0.620, 0.761, 0.698, 1.0), // #9EC2B2
                textMuted: (0.447, 0.588, 0.525, 1.0),   // #729686
                accent: (0.220, 0.878, 0.639, 1.0),      // #38E0A3
                accentFill: (0.000, 0.557, 0.392, 1.0),  // #008E64
                onAccent: (1.000, 1.000, 1.000, 1.0),    // #FFFFFF
                heroSurface: (0.000, 0.498, 0.353, 1.0), // #007F5A
                onHero: (1.000, 1.000, 1.000, 1.0)       // #FFFFFF
            )
        case .coral:
            return ModeTokens(
                bg: (0.078, 0.055, 0.051, 1.0),
                card: (0.114, 0.082, 0.078, 1.0),
                raised: (0.157, 0.114, 0.106, 1.0),
                textPrimary: (0.976, 0.925, 0.918, 1.0),
                textSecondary: (0.761, 0.671, 0.655, 1.0),
                textMuted: (0.580, 0.490, 0.475, 1.0),
                accent: (1.000, 0.455, 0.349, 1.0),
                accentFill: (0.831, 0.208, 0.110, 1.0),
                onAccent: (1.000, 1.000, 1.000, 1.0),
                heroSurface: (0.831, 0.208, 0.110, 1.0),
                onHero: (1.000, 1.000, 1.000, 1.0)
            )
        case .sky:
            return ModeTokens(
                bg: (0.039, 0.063, 0.094, 1.0),
                card: (0.067, 0.098, 0.149, 1.0),
                raised: (0.102, 0.145, 0.212, 1.0),
                textPrimary: (0.925, 0.953, 0.988, 1.0),
                textSecondary: (0.639, 0.706, 0.800, 1.0),
                textMuted: (0.463, 0.537, 0.639, 1.0),
                accent: (0.322, 0.659, 1.000, 1.0),
                accentFill: (0.039, 0.431, 0.941, 1.0),
                onAccent: (1.000, 1.000, 1.000, 1.0),
                heroSurface: (0.039, 0.431, 0.941, 1.0),
                onHero: (1.000, 1.000, 1.000, 1.0)
            )
        case .berry:
            return ModeTokens(
                bg: (0.086, 0.047, 0.067, 1.0),
                card: (0.129, 0.075, 0.102, 1.0),
                raised: (0.180, 0.106, 0.145, 1.0),
                textPrimary: (0.980, 0.925, 0.949, 1.0),
                textSecondary: (0.780, 0.655, 0.710, 1.0),
                textMuted: (0.600, 0.471, 0.529, 1.0),
                accent: (1.000, 0.435, 0.659, 1.0),
                accentFill: (0.839, 0.141, 0.420, 1.0),
                onAccent: (1.000, 1.000, 1.000, 1.0),
                heroSurface: (0.839, 0.141, 0.420, 1.0),
                onHero: (1.000, 1.000, 1.000, 1.0)
            )
        case .sage:
            return ModeTokens(
                bg: (0.055, 0.071, 0.059, 1.0),
                card: (0.086, 0.114, 0.094, 1.0),
                raised: (0.125, 0.165, 0.137, 1.0),
                textPrimary: (0.925, 0.949, 0.929, 1.0),
                textSecondary: (0.678, 0.745, 0.694, 1.0),
                textMuted: (0.502, 0.569, 0.518, 1.0),
                accent: (0.522, 0.808, 0.616, 1.0),
                accentFill: (0.290, 0.486, 0.349, 1.0),
                onAccent: (1.000, 1.000, 1.000, 1.0),
                heroSurface: (0.239, 0.420, 0.310, 1.0),
                onHero: (1.000, 1.000, 1.000, 1.0)
            )
        case .apricot:
            return ModeTokens(
                bg: (0.078, 0.063, 0.043, 1.0),
                card: (0.122, 0.098, 0.067, 1.0),
                raised: (0.173, 0.141, 0.098, 1.0),
                textPrimary: (0.980, 0.945, 0.894, 1.0),
                textSecondary: (0.769, 0.698, 0.608, 1.0),
                textMuted: (0.588, 0.522, 0.435, 1.0),
                accent: (0.980, 0.647, 0.255, 1.0),
                accentFill: (0.824, 0.424, 0.059, 1.0),
                onAccent: (1.000, 1.000, 1.000, 1.0),
                heroSurface: (0.824, 0.424, 0.059, 1.0),
                onHero: (1.000, 1.000, 1.000, 1.0)
            )
        }
    }
}

public enum ThemeAppearance: String, CaseIterable, Identifiable, Sendable {
    case light = "明亮浅色"
    case dark = "深色夜间"
    case system = "跟随系统"

    public var id: String { rawValue }

    public var colorScheme: ColorScheme? {
        switch self {
        case .light: return .light
        case .dark: return .dark
        case .system: return nil
        }
    }
}

@MainActor
@Observable
public final class ThemeManager {
    public static let shared = ThemeManager()

    private static let paletteKey = "lindesk_theme_palette_v1"
    private static let appearanceKey = "lindesk_theme_appearance_v1"

    public var palette: ThemePalette {
        didSet { UserDefaults.standard.set(palette.rawValue, forKey: Self.paletteKey) }
    }

    public var appearance: ThemeAppearance {
        didSet { UserDefaults.standard.set(appearance.rawValue, forKey: Self.appearanceKey) }
    }

    private init() {
        let pRaw = UserDefaults.standard.string(forKey: Self.paletteKey) ?? ""
        self.palette = ThemePalette(rawValue: pRaw) ?? .mint
        let aRaw = UserDefaults.standard.string(forKey: Self.appearanceKey) ?? ""
        self.appearance = ThemeAppearance(rawValue: aRaw) ?? .light
    }
}

/// 极简全局设计令牌（内容卡片保持克制净色 + 1px 细线，每屏仅单一主题强调色）
@MainActor
public enum AppTheme {
    public nonisolated static let tagRadius: CGFloat = 6
    public nonisolated static let controlRadius: CGFloat = 10
    public nonisolated static let innerCardRadius: CGFloat = 12
    public nonisolated static let cardRadius: CGFloat = 16

    public static var bg: Color {
        let p = ThemeManager.shared.palette
        return adaptive(light: p.lightTokens.bg, dark: p.darkTokens.bg)
    }

    public static var card: Color {
        let p = ThemeManager.shared.palette
        return adaptive(light: p.lightTokens.card, dark: p.darkTokens.card)
    }

    public static var raised: Color {
        let p = ThemeManager.shared.palette
        return adaptive(light: p.lightTokens.raised, dark: p.darkTokens.raised)
    }

    public static var hairline: Color {
        let p = ThemeManager.shared.palette
        let l = p.lightTokens.textPrimary
        let d = p.darkTokens.textPrimary
        return adaptive(light: (l.0, l.1, l.2, 0.08), dark: (d.0, d.1, d.2, 0.10))
    }

    public static var textPrimary: Color {
        let p = ThemeManager.shared.palette
        return adaptive(light: p.lightTokens.textPrimary, dark: p.darkTokens.textPrimary)
    }

    public static var textSecondary: Color {
        let p = ThemeManager.shared.palette
        return adaptive(light: p.lightTokens.textSecondary, dark: p.darkTokens.textSecondary)
    }

    public static var textMuted: Color {
        let p = ThemeManager.shared.palette
        return adaptive(light: p.lightTokens.textMuted, dark: p.darkTokens.textMuted)
    }

    public static var accent: Color {
        let p = ThemeManager.shared.palette
        return adaptive(light: p.lightTokens.accent, dark: p.darkTokens.accent)
    }

    public static var accentFill: Color {
        let p = ThemeManager.shared.palette
        return adaptive(light: p.lightTokens.accentFill, dark: p.darkTokens.accentFill)
    }

    public static var onAccent: Color {
        let p = ThemeManager.shared.palette
        return adaptive(light: p.lightTokens.onAccent, dark: p.darkTokens.onAccent)
    }

    public static var heroSurface: Color {
        let p = ThemeManager.shared.palette
        return adaptive(light: p.lightTokens.heroSurface, dark: p.darkTokens.heroSurface)
    }

    public static var onHero: Color {
        let p = ThemeManager.shared.palette
        return adaptive(light: p.lightTokens.onHero, dark: p.darkTokens.onHero)
    }

    public static var positive: Color {
        adaptive(light: (0.063, 0.620, 0.337, 1.0), dark: (0.220, 0.878, 0.639, 1.0))
    }

    public static var warning: Color {
        adaptive(light: (0.761, 0.333, 0.039, 1.0), dark: (0.961, 0.620, 0.043, 1.0))
    }

    public static var danger: Color {
        adaptive(light: (0.863, 0.149, 0.149, 1.0), dark: (0.973, 0.443, 0.443, 1.0))
    }

    /// 打卡前 5 分钟鲜艳强提醒专属渐变起止色
    public nonisolated static let urgentPunchStart = Color(hex: "#FF2E59")
    public nonisolated static let urgentPunchEnd = Color(hex: "#FF8C24")

    private static func adaptive(light: ThemePalette.RGBA, dark: ThemePalette.RGBA) -> Color {
        #if canImport(UIKit)
        return Color(uiColor: UIColor { traits in
            let c = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: c.3)
        })
        #else
        return Color(red: light.0, green: light.1, blue: light.2, opacity: light.3)
        #endif
    }
}

/// 兼容原有 LinTheme 引用的极简别名
@MainActor
public enum LinTheme {
    public static var mint: Color { AppTheme.accent }
    public static var coral: Color { AppTheme.danger }
    public static var tangerine: Color { AppTheme.warning }
    public static var sky: Color { AppTheme.accent }
    public static var emerald: Color { AppTheme.positive }

    public static var inkPrimary: Color { AppTheme.textPrimary }
    public static var inkSecondary: Color { AppTheme.textSecondary }
    public static var inkMuted: Color { AppTheme.textMuted }

    public static var cardSurface: Color { AppTheme.card }
    public static var cardStroke: Color { AppTheme.hairline }

    public nonisolated static let cornerCard: CGFloat = AppTheme.cardRadius
    public nonisolated static let cornerControl: CGFloat = AppTheme.controlRadius

    public static var springBackdrop: some View {
        AppTheme.bg.ignoresSafeArea()
    }
}

public extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&int)
        let r, g, b, a: UInt64
        switch cleaned.count {
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 168, 132)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255.0,
            green: Double(g) / 255.0,
            blue: Double(b) / 255.0,
            opacity: Double(a) / 255.0
        )
    }
}

/// 统一简约内容卡片容器（实心净面 + 1px 细线边框，绝不在内容层堆砌花哨背景渐变）
public struct LinCard<Content: View>: View {
    private let highlightedBorder: Color?
    private let cornerRadius: CGFloat
    private let content: Content

    public init(
        tintColor: Color? = nil,
        cornerRadius: CGFloat = AppTheme.cardRadius,
        @ViewBuilder content: () -> Content
    ) {
        self.highlightedBorder = tintColor?.opacity(0.32)
        self.cornerRadius = cornerRadius
        self.content = content()
    }

    public var body: some View {
        content
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(AppTheme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(highlightedBorder ?? AppTheme.hairline, lineWidth: 1)
            )
    }
}

// MARK: - 极简多套主题选择弹窗

public struct ThemeSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable private var manager = ThemeManager.shared

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("外观模式")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppTheme.textMuted)

                        Picker("外观模式", selection: $manager.appearance) {
                            ForEach(ThemeAppearance.allCases) { mode in
                                Text(mode.rawValue).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("选择简约主题配色（共 6 套）")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(AppTheme.textMuted)

                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(ThemePalette.allCases) { item in
                                let isSelected = manager.palette == item
                                Button {
                                    withAnimation(.snappy(duration: 0.25)) {
                                        manager.palette = item
                                    }
                                } label: {
                                    VStack(alignment: .leading, spacing: 10) {
                                        HStack {
                                            Circle()
                                                .fill(item.swatchColor)
                                                .frame(width: 22, height: 22)
                                            Spacer()
                                            if isSelected {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .font(.subheadline)
                                                    .foregroundStyle(AppTheme.accent)
                                            }
                                        }

                                        HStack(spacing: 4) {
                                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                                .fill(Color(
                                                    red: item.lightTokens.heroSurface.0,
                                                    green: item.lightTokens.heroSurface.1,
                                                    blue: item.lightTokens.heroSurface.2
                                                ))
                                                .frame(height: 6)
                                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                                .fill(Color(
                                                    red: item.lightTokens.raised.0,
                                                    green: item.lightTokens.raised.1,
                                                    blue: item.lightTokens.raised.2
                                                ))
                                                .frame(width: 18, height: 6)
                                        }

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(item.title)
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(AppTheme.textPrimary)
                                                .lineLimit(1)
                                            Text(item.subtitle)
                                                .font(.caption2)
                                                .foregroundStyle(AppTheme.textMuted)
                                                .lineLimit(1)
                                        }
                                    }
                                    .padding(12)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(
                                        RoundedRectangle(cornerRadius: AppTheme.innerCardRadius, style: .continuous)
                                            .fill(AppTheme.card)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: AppTheme.innerCardRadius, style: .continuous)
                                            .strokeBorder(isSelected ? AppTheme.accent : AppTheme.hairline, lineWidth: isSelected ? 2 : 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Text("全局采用简约克制配色，仅保留单一主题强调色与轻盈微染底色；上下班前 5 分钟打卡与锁屏提醒仍保持高辨识鲜艳警报。")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textMuted)
                }
                .padding(16)
            }
            .background(AppTheme.bg)
            .navigationTitle("外观与主题配色")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
