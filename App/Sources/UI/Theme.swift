import SwiftUI

/// Monochrome palette: pure black background, white ink, Liquid Glass panels.
/// Colour is reserved for what must stand out — a fault, a low battery, a warning.
/// All glass usage funnels through these modifiers so the iOS 26 API lives in one place.
enum Theme {
    static let accent = Color.white
    static let ink = Color.white
    static let dim = Color.white.opacity(0.55)
    static let faint = Color.white.opacity(0.10)
    static let hairline = Color.white.opacity(0.14)
    static let ok = Color.white
    static let warn = Color(red: 1.0, green: 0.80, blue: 0.35)
    static let bad = Color(red: 1.0, green: 0.38, blue: 0.38)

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

struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 24
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        Group {
            if #available(iOS 26.0, *) {
                content.glassEffect(.regular, in: shape)
            } else {
                content.background(.ultraThinMaterial, in: shape)
            }
        }
        .overlay(shape.stroke(Theme.hairline, lineWidth: 0.5))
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

/// Black & white switch: white track + black knob when on, dim track + white knob when off.
struct MonoToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            configuration.label
            Spacer(minLength: 8)
            ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                Capsule()
                    .fill(configuration.isOn ? Color.white : Color.white.opacity(0.16))
                    .frame(width: 52, height: 32)
                Circle()
                    .fill(configuration.isOn ? Color.black : Color.white)
                    .frame(width: 26, height: 26)
                    .padding(3)
            }
            .animation(.spring(response: 0.25, dampingFraction: 0.8), value: configuration.isOn)
        }
        .contentShape(Rectangle())
        .onTapGesture { configuration.isOn.toggle() }
    }
}

extension View {
    /// Liquid Glass card background.
    func glassCard(cornerRadius: CGFloat = 24) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius))
    }

    @ViewBuilder
    func glassButton(prominent: Bool = false) -> some View {
        if prominent {
            self.buttonStyle(MonoProminentButtonStyle())
        } else if #available(iOS 26.0, *) {
            self.buttonStyle(.glass)
        } else {
            self.buttonStyle(.bordered)
        }
    }

    /// Pad + glass, the common "panel" look.
    func panel(_ padding: CGFloat = 18) -> some View {
        self.padding(padding).glassCard()
    }

    /// Text field look used across the app.
    func monoField() -> some View {
        self.padding(.vertical, 12).padding(.horizontal, 14)
            .background(Theme.faint, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.hairline, lineWidth: 0.5))
    }
}
