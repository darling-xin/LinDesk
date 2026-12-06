import SwiftUI

@MainActor
private struct LinLiquidGlassModifier<S: InsettableShape>: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var colorScheme

    let tint: Color?
    let interactive: Bool
    let shape: S

    func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background(tint ?? AppTheme.raised, in: shape)
                .overlay(shape.strokeBorder(AppTheme.hairline, lineWidth: 1))
        } else {
            #if compiler(>=6.2)
            if #available(iOS 26.0, *) {
                let base: Glass = tint.map { Glass.regular.tint($0) } ?? .regular
                let configured: Glass = interactive ? base.interactive() : base
                content.glassEffect(configured, in: shape)
            } else {
                fallbackView(content: content)
            }
            #else
            fallbackView(content: content)
            #endif
        }
    }

    @ViewBuilder
    private func fallbackView(content: Content) -> some View {
        let specular = Color.white.opacity(colorScheme == .dark ? 0.16 : 0.72)
        content
            .background(.ultraThinMaterial, in: shape)
            .background {
                if let tint {
                    shape.fill(tint.opacity(0.14))
                }
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: [specular, AppTheme.hairline],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
            }
            .shadow(color: Color.black.opacity(colorScheme == .dark ? 0.22 : 0.05), radius: 8, x: 0, y: 2)
    }
}

public extension View {
    @MainActor
    @ViewBuilder
    func linLiquidGlass<S: InsettableShape>(
        tint: Color? = nil,
        interactive: Bool = false,
        in shape: S = Capsule()
    ) -> some View {
        modifier(LinLiquidGlassModifier(tint: tint, interactive: interactive, shape: shape))
    }

    @MainActor
    @ViewBuilder
    func linGlassButtonStyle(prominent: Bool = false, tint: Color? = nil) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            if prominent {
                self.buttonStyle(.glassProminent)
                    .tint(tint ?? AppTheme.accentFill)
                    .foregroundStyle(AppTheme.onAccent)
            } else {
                self.buttonStyle(.glass)
                    .tint(tint ?? AppTheme.accent)
            }
        } else {
            fallbackButtonStyle(prominent: prominent, tint: tint)
        }
        #else
        fallbackButtonStyle(prominent: prominent, tint: tint)
        #endif
    }

    @MainActor
    @ViewBuilder
    private func fallbackButtonStyle(prominent: Bool, tint: Color?) -> some View {
        if prominent {
            self.buttonStyle(.borderedProminent)
                .tint(tint ?? AppTheme.accentFill)
                .foregroundStyle(AppTheme.onAccent)
        } else {
            self.buttonStyle(.bordered)
                .tint(tint ?? AppTheme.accent)
        }
    }
}

/// 封装 iOS 26 GlassEffectContainer，支持相邻液态玻璃胶囊自然融合与形变动画
public struct LinGlassContainer<Content: View>: View {
    private let spacing: CGFloat
    private let content: Content

    public init(spacing: CGFloat = 12, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    public var body: some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) {
                content
            }
        } else {
            content
        }
        #else
        content
        #endif
    }
}
