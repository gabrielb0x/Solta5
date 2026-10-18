import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Battery ring (hero). White while healthy; amber/red only when it gets low.
struct BatteryRing: View {
    var pct: Double?
    var soh: Double?
    var charging = false

    var body: some View {
        let p = max(0, min(100, pct ?? 0))
        let color = Theme.batteryColor(pct)
        ZStack {
            Circle()
                .stroke(Theme.faint, lineWidth: 10)
            Circle()
                .trim(from: 0, to: CGFloat(p / 100))
                .stroke(color, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.5), value: p)
            VStack(spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 1) {
                    Text(pct == nil ? "—" : "\(Int(p.rounded()))")
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    if pct != nil {
                        Text("%").font(.system(size: 18, weight: .semibold, design: .rounded))
                    }
                }
                .foregroundStyle(color)
                if charging {
                    Label("Charging", systemImage: "bolt.fill").font(.caption2).foregroundStyle(Theme.dim)
                } else if let soh = soh {
                    Text("Health \(Int(soh.rounded()))%").font(.caption2).foregroundStyle(Theme.dim)
                }
            }
        }
        .frame(width: 140, height: 140)
    }
}

struct StatTile: View {
    var label: String
    var value: String
    var unit: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption2).foregroundStyle(Theme.dim)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value).font(.system(.title3, design: .rounded)).fontWeight(.semibold).monospacedDigit()
                Text(unit).font(.caption).foregroundStyle(Theme.dim)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 10).padding(.horizontal, 12)
        .glassCard(cornerRadius: 16)
    }
}

enum ChipKind { case neutral, strong, warn, bad }

/// Status pill. `strong` = filled white (an "on" state), `neutral` = outlined.
struct Chip: View {
    var text: String
    var kind: ChipKind = .neutral
    var icon: String?

    var body: some View {
        let content = HStack(spacing: 5) {
            if let icon = icon { Image(systemName: icon).font(.caption2) }
            Text(text).font(.caption).fontWeight(.medium)
        }
        .padding(.vertical, 6).padding(.horizontal, 12)

        switch kind {
        case .strong:
            content.foregroundStyle(Color.black).background(Color.white, in: Capsule())
        case .neutral:
            content.foregroundStyle(Theme.ink).overlay(Capsule().stroke(Theme.hairline, lineWidth: 1))
        case .warn:
            content.foregroundStyle(Theme.warn).overlay(Capsule().stroke(Theme.warn.opacity(0.5), lineWidth: 1))
        case .bad:
            content.foregroundStyle(Theme.bad).overlay(Capsule().stroke(Theme.bad.opacity(0.6), lineWidth: 1))
        }
    }
}

struct SectionHeader: View {
    var icon: String
    var title: String
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundStyle(Theme.dim)
            Text(title).font(.headline)
            Spacer()
        }
    }
}

/// Square quick-control tile (e.g. tail light): white when on, glass when off.
struct ControlTile: View {
    var icon: String
    var title: String
    var isOn: Bool?
    var busy = false
    var action: () -> Void

    var body: some View {
        let on = isOn == true
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: icon).font(.title3)
                    Spacer()
                    if busy { ProgressView().controlSize(.small).tint(on ? .black : .white) }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.weight(.semibold))
                    Text(isOn.map { $0 ? "On" : "Off" } ?? "—").font(.caption)
                        .foregroundStyle(on ? Color.black.opacity(0.6) : Theme.dim)
                }
            }
            .foregroundStyle(on ? Color.black : Theme.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background {
                if on {
                    RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white)
                } else {
                    Color.clear.glassCard(cornerRadius: 20)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isOn == nil || busy)
        .animation(.easeInOut(duration: 0.2), value: on)
    }
}

/// Floating Liquid Glass navbar pinned to the bottom. Holds the app's top-level
/// destinations; the gear lives here instead of as a loose button in the header.
struct GlassNavBar: View {
    enum Tab { case scooter, settings }
    var current: Tab = .scooter
    var onSelect: (Tab) -> Void

    var body: some View {
        HStack(spacing: 6) {
            item(.scooter, icon: "scooter", label: "Scooter")
            item(.settings, icon: "gearshape", label: "Settings")
        }
        .padding(6)
        .glassCard(cornerRadius: 30)
        .shadow(color: .black.opacity(0.4), radius: 14, y: 6)
    }

    private func item(_ tab: Tab, icon: String, label: String) -> some View {
        let active = tab == current
        return Button { onSelect(tab) } label: {
            HStack(spacing: 7) {
                Image(systemName: icon).font(.body.weight(.semibold))
                Text(label).font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(active ? Color.black : Theme.ink)
            .padding(.vertical, 10).padding(.horizontal, 18)
            .background {
                if active { Capsule().fill(Color.white) }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.2), value: active)
    }
}

/// A captcha / QR image on a white card.
struct WhiteImageCard: View {
    let data: Data
    var height: CGFloat = 70

    var body: some View {
        #if canImport(UIKit)
        if let ui = UIImage(data: data) {
            Image(uiImage: ui).resizable().interpolation(.medium).scaledToFit()
                .frame(height: height)
                .padding(8)
                .frame(maxWidth: .infinity)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        #endif
    }
}
