import SwiftUI

/// Battery ring (hero), colored by charge level.
struct BatteryRing: View {
    var pct: Double?
    var soh: Double?

    var body: some View {
        let p = max(0, min(100, pct ?? 0))
        let color = Theme.batteryColor(pct)
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.10), lineWidth: 12)
            Circle()
                .trim(from: 0, to: CGFloat(p / 100))
                .stroke(color, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.5), value: p)
            VStack(spacing: 2) {
                Text(pct == nil ? "—" : "\(Int(p.rounded()))")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(color)
                + Text(pct == nil ? "" : "%")
                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                    .foregroundStyle(color)
                if let soh = soh {
                    Text("SOH \(Int(soh.rounded()))%")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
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
            Text(label).font(.caption2).foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value).font(.system(.title3, design: .rounded)).fontWeight(.semibold)
                Text(unit).font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 10).padding(.horizontal, 12)
        .glassCard(cornerRadius: 16)
    }
}

enum ChipKind { case neutral, ok, warn, bad, accent }

struct Chip: View {
    var text: String
    var kind: ChipKind = .neutral

    private var color: Color {
        switch kind {
        case .ok: return Theme.ok
        case .warn: return Theme.warn
        case .bad: return Theme.bad
        case .accent: return Theme.accent
        case .neutral: return .secondary
        }
    }

    var body: some View {
        Text(text)
            .font(.caption).fontWeight(.medium)
            .foregroundStyle(kind == .neutral ? Color.primary : color)
            .padding(.vertical, 6).padding(.horizontal, 12)
            .background(color.opacity(0.16), in: Capsule())
            .overlay(Capsule().stroke(color.opacity(0.35), lineWidth: 1))
    }
}

struct SectionHeader: View {
    var icon: String
    var title: String
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundStyle(Theme.accent)
            Text(title).font(.headline)
            Spacer()
        }
    }
}
