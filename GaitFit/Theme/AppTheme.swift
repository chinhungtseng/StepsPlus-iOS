import SwiftUI
import UIKit

nonisolated enum AppTheme {
    private static func dynamic(light: UIColor, dark: UIColor) -> Color {
        Color(
            UIColor { traits in
                traits.userInterfaceStyle == .dark ? dark : light
            }
        )
    }

    static let canvas = dynamic(
        light: UIColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),
        dark: UIColor(red: 0.043, green: 0.051, blue: 0.063, alpha: 1.0)
    )

    static let surface = dynamic(
        light: UIColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),
        dark: UIColor(red: 0.082, green: 0.098, blue: 0.125, alpha: 1.0)
    )

    static let subtleFill = dynamic(
        light: UIColor(red: 0.953, green: 0.961, blue: 0.973, alpha: 1.0),
        dark: UIColor(red: 0.118, green: 0.141, blue: 0.180, alpha: 1.0)
    )

    static let borderLeading = dynamic(
        light: UIColor.black.withAlphaComponent(0.09),
        dark: UIColor.white.withAlphaComponent(0.16)
    )

    static let borderTrailing = dynamic(
        light: UIColor.black.withAlphaComponent(0.04),
        dark: UIColor.white.withAlphaComponent(0.04)
    )

    static let border = dynamic(
        light: UIColor.black.withAlphaComponent(0.075),
        dark: UIColor.white.withAlphaComponent(0.10)
    )

    static let hairline = dynamic(
        light: UIColor.black.withAlphaComponent(0.06),
        dark: UIColor.white.withAlphaComponent(0.08)
    )

    static let ink = Color.primary
    static let mutedInk = Color.secondary

    static let accent = dynamic(
        light: UIColor(red: 0.055, green: 0.580, blue: 0.490, alpha: 1.0),
        dark: UIColor(red: 0.133, green: 0.827, blue: 0.698, alpha: 1.0)
    )

    static let accentSecondary = dynamic(
        light: UIColor(red: 0.051, green: 0.498, blue: 0.620, alpha: 1.0),
        dark: UIColor(red: 0.220, green: 0.741, blue: 0.973, alpha: 1.0)
    )

    static let destructive = dynamic(
        light: UIColor(red: 0.839, green: 0.235, blue: 0.247, alpha: 1.0),
        dark: UIColor(red: 1.000, green: 0.420, blue: 0.420, alpha: 1.0)
    )

    static let warning = dynamic(
        light: UIColor(red: 0.851, green: 0.510, blue: 0.094, alpha: 1.0),
        dark: UIColor(red: 0.984, green: 0.749, blue: 0.141, alpha: 1.0)
    )

    static let ctaBackground = dynamic(
        light: UIColor(red: 0.071, green: 0.086, blue: 0.110, alpha: 1.0),
        dark: UIColor(red: 0.965, green: 0.976, blue: 0.988, alpha: 1.0)
    )

    static let ctaForeground = dynamic(
        light: UIColor.white,
        dark: UIColor(red: 0.043, green: 0.051, blue: 0.063, alpha: 1.0)
    )

    static let accentGradient = LinearGradient(
        colors: [accent, accentSecondary],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let destructiveGradient = LinearGradient(
        colors: [destructive, destructive.opacity(0.82)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}
