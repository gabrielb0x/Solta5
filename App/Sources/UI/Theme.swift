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

    func body(content: Content) -> some View {
        content.glassEffect(appearance.glassEffect.interactive(interactive), in: shape)
    }
}

private struct AppGlassButton: ViewModifier {
    @Environment(\.appAppearance) private var appearance
    let prominent: Bool

    func body(content: Content) -> some View {
        if prominent {
            content.buttonStyle(.glassProminent)
                .controlSize(.large)
        } else {
            content.buttonStyle(.glass(appearance.glassEffect.interactive()))
                .foregroundStyle(.tint)
        }
    }
}

/// Liquid Glass switch with an accent-colored track when enabled.
struct MonoToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        MonoToggleBody(configuration: configuration)
    }

    private struct MonoToggleBody: View {
        let configuration: ToggleStyleConfiguration
        @Environment(\.isEnabled) private var isEnabled
        @Environment(\.appAppearance) private var appearance

        var body: some View {
            HStack(spacing: 12) {
                configuration.label
                Spacer(minLength: 8)
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    Capsule()
                        .fill(configuration.isOn ? appearance.accent.fillColor : Color.clear)
                        .frame(width: 52, height: 32)
                        .appGlass(in: Capsule(), interactive: true)
                        .overlay {
                            if configuration.isOn { Capsule().strokeBorder(appearance.accent.color.opacity(0.45)) }
                        }
                    Circle()
                        .fill(configuration.isOn ? appearance.accent.inkOnColor : Color.white)
                        .frame(width: 26, height: 26)
                        .shadow(color: .black.opacity(0.25), radius: 1.5, y: 1)
                        .padding(3)
                }
                .opacity(isEnabled ? 1 : 0.4)
                .animation(.spring(response: 0.25, dampingFraction: 0.8), value: configuration.isOn)
            }
            .contentShape(Rectangle())
            .onTapGesture { if isEnabled { configuration.isOn.toggle() } }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isButton)
            .accessibilityValue(L10n.text(configuration.isOn ? "On" : "Off"))
            .accessibilityAction { if isEnabled { configuration.isOn.toggle() } }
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

    func appGlass(in shape: some Shape, interactive: Bool = false) -> some View {
        modifier(AppGlassSurface(shape: shape, interactive: interactive))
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
