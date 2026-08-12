import SwiftUI
import UIKit

enum Theme {
    enum Spacing {
        static let xSmall: CGFloat = 6
        static let small: CGFloat = 10
        static let medium: CGFloat = 16
        static let large: CGFloat = 24
        static let xLarge: CGFloat = 32
        static let section: CGFloat = 36
    }

    enum Radius {
        static let small: CGFloat = 10
        static let medium: CGFloat = 16
        static let large: CGFloat = 24
    }

    enum Motion {
        static let quick = Animation.snappy(duration: 0.22)
        static let standard = Animation.smooth(duration: 0.38)
    }

    enum Colors {
        static let accent = Color("BrandTerracotta")
        static let location = Color(uiColor: .systemBlue)
        static let onAccent = Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? .black : .white
        })
        static let canvas = Color("BrandSurface")
        static let ink = Color("BrandInk")
        static let surface = Color(uiColor: .systemBackground)
        static let surfaceMuted = Color(uiColor: .secondarySystemBackground)
        static let textSecondary = ink.opacity(0.68)
        static let textTertiary = ink.opacity(0.48)
        static let border = ink.opacity(0.11)
        static let darkPanel = Color.black.opacity(0.82)
        static let onDarkSecondary = Color.white.opacity(0.72)

        // Compatibility aliases used by existing feature surfaces.
        static let sand = canvas
        static let moss = ink
    }
}

extension View {
    func pageMargins() -> some View {
        padding(.horizontal, Theme.Spacing.medium)
    }

    func cardSurface(radius: CGFloat = Theme.Radius.medium) -> some View {
        background(Theme.Colors.surface, in: .rect(cornerRadius: radius))
            .overlay {
                RoundedRectangle(cornerRadius: radius)
                    .stroke(Theme.Colors.border, lineWidth: 1)
            }
    }

    func darkPanel(radius: CGFloat = Theme.Radius.medium) -> some View {
        background(Theme.Colors.darkPanel, in: .rect(cornerRadius: radius))
            .overlay {
                RoundedRectangle(cornerRadius: radius)
                    .stroke(.white.opacity(0.14), lineWidth: 1)
            }
    }

    func liquidGlassSheetChrome() -> some View {
        presentationDragIndicator(.visible)
            .presentationCornerRadius(Theme.Radius.large)
            .presentationBackground(.ultraThinMaterial)
    }

    func brandGlassButton() -> some View {
        buttonStyle(.glass)
            .tint(Theme.Colors.accent)
    }

    func brandGlassProminentButton() -> some View {
        buttonStyle(.glassProminent)
            .tint(Theme.Colors.accent)
    }
}

struct AccentActionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Theme.Colors.onAccent)
            .padding(.horizontal, Theme.Spacing.medium)
            .frame(minHeight: 50)
            .background(
                Theme.Colors.accent.opacity(configuration.isPressed ? 0.82 : 1),
                in: .rect(cornerRadius: Theme.Radius.small)
            )
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(Theme.Motion.quick, value: configuration.isPressed)
    }
}

struct SurfaceActionButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Theme.Colors.ink)
            .padding(.horizontal, Theme.Spacing.medium)
            .frame(minHeight: 50)
            .background(
                Theme.Colors.surface.opacity(configuration.isPressed ? 0.72 : 1),
                in: .rect(cornerRadius: Theme.Radius.small)
            )
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.small)
                    .stroke(Theme.Colors.border, lineWidth: 1)
            }
    }
}

struct DarkIconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.white)
            .background(
                Color.black.opacity(configuration.isPressed ? 0.9 : 0.72),
                in: .circle
            )
            .overlay {
                Circle().stroke(.white.opacity(0.16), lineWidth: 1)
            }
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(Theme.Motion.quick, value: configuration.isPressed)
    }
}

struct SurfaceIconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Theme.Colors.ink)
            .background(
                Theme.Colors.surface.opacity(configuration.isPressed ? 0.72 : 1),
                in: .circle
            )
            .overlay {
                Circle().stroke(Theme.Colors.border, lineWidth: 1)
            }
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(Theme.Motion.quick, value: configuration.isPressed)
    }
}
