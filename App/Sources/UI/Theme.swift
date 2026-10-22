import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Monochrome palette: true black, white ink, colour only for what must stand out
/// (a fault, a low battery, a warning). Content sits on quiet solid surfaces; Liquid
/// Glass is kept for what you touch and for navigation, as Apple recommends — it also
/// keeps the number of glass layers on screen low.
enum Theme {
    static let accent = Color.white
    static let ink = Color.white
    static let dim = Color.white.opacity(0.55)
    static let faint = Color.white.opacity(0.10)
    static let hairline = Color.white.opacity(0.12)
    static let ok = Color.white
    static let warn = Color(red: 1.0, green: 0.80, blue: 0.35)
    static let bad = Color(red: 1.0, green: 0.38, blue: 0.38)
    #if canImport(UIKit)
    /// Same grey as grouped form rows, so cards and settings lists match.
    static let surface = Color(uiColor: .secondarySystemGroupedBackground)
    #else
    static let surface = Color(white: 0.11)
    #endif

    static let cardRadius: CGFloat = 26

    static func batteryColor(_ pct: Double?) -> Color {
        guard let p = pct else { return dim }
        if p <= 15 { return bad }
        if p <= 30 { return warn }
        return ink
    }

    /// App-wide background: true black (also lets OLED screens switch pixels off).
    static var background: some View {
        Color.black.ignoresSafeArea()
    }
}

/// Solid white capsule with black text — the one "primary" action per screen.
struct MonoProminentButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        MonoProminentBody(configuration: configuration)
    }

    private struct MonoProminentBody: View {
        let configuration: ButtonStyleConfiguration
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.black)
                .padding(.vertical, 13)
                .padding(.horizontal, 20)
                .background(Capsule().fill(Color.white.opacity(isEnabled ? 1 : 0.35)))
                .contentShape(Capsule())
                .scaleEffect(configuration.isPressed ? 0.97 : 1)
                .opacity(configuration.isPressed ? 0.85 : 1)
                .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
        }
    }
}

/// Black & white Liquid Glass switch: the track is a glass capsule that fills white
/// when on; the knob is a solid pill (black on the white track, white on clear glass).
struct MonoToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        MonoToggleBody(configuration: configuration)
    }

    private struct MonoToggleBody: View {
        let configuration: ToggleStyleConfiguration
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            HStack(spacing: 12) {
                configuration.label
                Spacer(minLength: 8)
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    // Glass track; a white fill rides on top when on so the state
                    // still reads clearly in the monochrome theme.
                    Capsule()
                        .fill(configuration.isOn ? Color.white : Color.clear)
                        .frame(width: 52, height: 32)
                        .glassEffect(.regular.interactive(), in: .capsule)
                    Circle()
                        .fill(configuration.isOn ? Color.black : Color.white)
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
            .accessibilityValue(configuration.isOn ? "On" : "Off")
            .accessibilityAction { if isEnabled { configuration.isOn.toggle() } }
        }
    }
}

extension View {
    /// Content card: a quiet solid surface (no glass — that is for controls).
    func card(_ padding: CGFloat = 18, radius: CGFloat = Theme.cardRadius) -> some View {
        self.padding(padding)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }

    /// Older name used by the sign-in sheets.
    func panel(_ padding: CGFloat = 18) -> some View { card(padding) }

    /// Liquid Glass for a tappable custom control; reacts to touch like system buttons.
    func glassControl(radius: CGFloat = 22) -> some View {
        glassEffect(.regular.interactive(), in: .rect(cornerRadius: radius))
    }

    @ViewBuilder
    func glassButton(prominent: Bool = false) -> some View {
        if prominent {
            self.buttonStyle(MonoProminentButtonStyle())
        } else {
            self.buttonStyle(.glass)
        }
    }

    /// Text field look used across the app.
    func monoField() -> some View {
        self.padding(.vertical, 12).padding(.horizontal, 14)
            .background(Theme.faint, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.hairline, lineWidth: 0.5))
    }
}
