import SwiftUI

/// Brand palette + Liquid Glass helpers. All glass usage funnels through these
/// modifiers so the iOS 26 API lives in one place.
enum Theme {
    static let accent = Color(red: 0.36, green: 0.78, blue: 1.0)   // electric cyan-blue
    static let accent2 = Color(red: 0.55, green: 0.5, blue: 1.0)   // violet
    static let ok = Color(red: 0.30, green: 0.85, blue: 0.55)
    static let warn = Color(red: 1.0, green: 0.76, blue: 0.27)
    static let bad = Color(red: 1.0, green: 0.42, blue: 0.42)

    static func batteryColor(_ pct: Double?) -> Color {
        guard let p = pct else { return .secondary }
        if p <= 15 { return bad }
        if p <= 35 { return warn }
        return ok
    }

    /// App-wide background: a deep gradient the glass floats over.
    static var background: some View {
        LinearGradient(
            colors: [Color(red: 0.05, green: 0.07, blue: 0.11),
                     Color(red: 0.08, green: 0.09, blue: 0.16),
                     Color(red: 0.04, green: 0.05, blue: 0.09)],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
}

struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 24
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background(.ultraThinMaterial, in: shape)
        }
    }
}

extension View {
    /// Liquid Glass card background.
    func glassCard(cornerRadius: CGFloat = 24) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius))
    }

    @ViewBuilder
    func glassButton(prominent: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            if prominent { self.buttonStyle(.glassProminent) } else { self.buttonStyle(.glass) }
        } else {
            if prominent { self.buttonStyle(.borderedProminent) } else { self.buttonStyle(.bordered) }
        }
    }

    /// Pad + glass, the common "panel" look.
    func panel(_ padding: CGFloat = 18) -> some View {
        self.padding(padding).glassCard()
    }
}
