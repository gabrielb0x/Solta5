import SwiftUI

/// A dark backdrop with enough contrast for the native glass highlights.
enum Theme {
    static let ink = Color.white
    static let dim = Color.white.opacity(0.68)
    static let faint = Color.white.opacity(0.10)
    static let hairline = Color.white.opacity(0.12)
    static let warn = Color(red: 1.0, green: 0.80, blue: 0.35)
    static let bad = Color(red: 1.0, green: 0.38, blue: 0.38)

    static let cardRadius: CGFloat = 26

    static func batteryColor(_ pct: Double?, accent: Color) -> Color {
        guard let p = pct, (0...100).contains(p) else { return dim }
        if p <= 15 { return bad }
        if p <= 30 { return warn }
        return accent
    }

    static func batterySymbol(_ pct: Double?, charging: Bool) -> String {
        if charging { return "battery.100percent.bolt" }
        guard let pct, (0...100).contains(pct) else { return "battery.0percent" }
        switch pct {
        case 88...: return "battery.100percent"
        case 63...: return "battery.75percent"
        case 38...: return "battery.50percent"
        case 13...: return "battery.25percent"
        default: return "battery.0percent"
        }
    }

    static var background: some View { AppBackdrop() }
}

private struct AppBackdrop: View {
    @Environment(\.appAppearance) private var appearance

    var body: some View {
        Color.black.overlay {
            if let highlight = appearance.backdrop.highlight {
                RadialGradient(colors: [highlight, .black], center: .topTrailing, startRadius: 0, endRadius: 580)
            }
        }
        .ignoresSafeArea()
    }
}

private struct AppGlassSurface<Surface: Shape>: ViewModifier {
    @Environment(\.appAppearance) private var appearance
    let shape: Surface
    let interactive: Bool
    let accented: Bool

    func body(content: Content) -> some View {
        let material = accented ? appearance.selectedGlassEffect : appearance.glassEffect
        content.glassEffect(material.interactive(interactive), in: shape)
    }
}

private struct AppGlassButton: ViewModifier {
    @Environment(\.appAppearance) private var appearance
    let prominent: Bool

    func body(content: Content) -> some View {
        if prominent {
            content.buttonStyle(.glassProminent)
                .foregroundStyle(.black)
                .controlSize(.large)
        } else {
            content.buttonStyle(.glass(appearance.glassEffect.interactive()))
                .foregroundStyle(.tint)
        }
    }
}

extension View {
    func card(_ padding: CGFloat = 18, radius: CGFloat = Theme.cardRadius) -> some View {
        self.padding(padding)
            .appGlass(in: RoundedRectangle(cornerRadius: radius))
    }

    /// Older name used by the sign-in sheets.
    func panel(_ padding: CGFloat = 18) -> some View { card(padding) }

    /// Liquid Glass for a tappable custom control; reacts to touch like system buttons.
    func glassControl(radius: CGFloat = 22) -> some View {
        appGlass(in: RoundedRectangle(cornerRadius: radius), interactive: true)
    }

    func appGlass(in shape: some Shape, interactive: Bool = false, accented: Bool = false) -> some View {
        modifier(AppGlassSurface(shape: shape, interactive: interactive, accented: accented))
    }

    func glassButton(prominent: Bool = false) -> some View {
        modifier(AppGlassButton(prominent: prominent))
    }

    /// Text field look used across the app.
    func monoField() -> some View {
        self.padding(.vertical, 12).padding(.horizontal, 14)
            .appGlass(in: RoundedRectangle(cornerRadius: 14))
    }
}
