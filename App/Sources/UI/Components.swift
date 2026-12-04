import Solta5Core
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct DashboardBattery: View {
    @Environment(\.appAppearance) private var appearance
    let charge: Double?
    let charging: Bool
    var remainingBatteryCapacityMah: Double? = nil

    var body: some View {
        let alignment: HorizontalAlignment = appearance.batteryGauge == .ring ? .center : .leading
        VStack(alignment: alignment, spacing: 6) {
            gauge
            if let remainingBatteryCapacityMah {
                let capacity = Fmt.whole(remainingBatteryCapacityMah)
                VStack(alignment: alignment, spacing: 2) {
                    Text("Remaining capacity")
                        .font(.caption2)
                        .foregroundStyle(Theme.dim)
                    Text(verbatim: "\(capacity)\u{00A0}mAh")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(appearance.accent.color)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Remaining capacity")
                .accessibilityValue(L10n.format("%@ milliamp-hours", capacity))
            }
        }
    }

    @ViewBuilder
    private var gauge: some View {
        switch appearance.batteryGauge {
        case .ring:
            BatteryRing(pct: charge, charging: charging, size: 106, lineWidth: 9)
        case .compact:
            VStack(alignment: .leading, spacing: 2) {
                Label(charging ? "Charging" : "Battery", systemImage: Theme.batterySymbol(charge, charging: charging))
                    .font(.footnote)
                    .foregroundStyle(Theme.dim)
                Text(Fmt.percent(charge))
                    .font(.system(.title, design: .rounded).weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.batteryColor(charge, accent: appearance.accent.color))
            }
            .accessibilityElement(children: .combine)
        }
    }
}

/// The healthy battery gauge follows the accent. Low charge uses warning colors.
struct BatteryRing: View {
    @Environment(\.appAppearance) private var appearance
    var pct: Double?
    var charging = false
    var size: CGFloat = 128
    var lineWidth: CGFloat = 12

    var body: some View {
        let level = pct.flatMap { (0...100).contains($0) ? $0 : nil }
        let p = level ?? 0
        let color = Theme.batteryColor(level, accent: appearance.accent.color)
        ZStack {
            Circle()
                .stroke(Theme.faint, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(p / 100))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.5), value: p)
            VStack(spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 1) {
                    Text(level == nil ? "—" : Fmt.whole(p))
                        .font(.system(size: size * 0.3, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(value: p))
                    if level != nil {
                        Text("%").font(.system(size: size * 0.12, weight: .semibold, design: .rounded))
                    }
                }
                .foregroundStyle(color)
                Group {
                    if charging {
                        Label("Charging", systemImage: "bolt.fill")
                    } else {
                        Text("Battery")
                    }
                }
                .font(.caption2.weight(.medium))
                .foregroundStyle(Theme.dim)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: size * 0.78)
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Battery")
        .accessibilityValue(level.map { L10n.format("%@ percent", Fmt.whole($0)) } ?? L10n.text("Unknown"))
    }
}

/// One reading inside a group of metrics.
struct MetricTile: View {
    @Environment(\.appAppearance) private var appearance
    var title: String
    var value: String
    var unit = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(L10n.text(title)).font(.caption).foregroundStyle(Theme.dim)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(.title3, design: .rounded).weight(.semibold))
                    .foregroundStyle(value == "—" ? Theme.dim : appearance.accent.color)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if !unit.isEmpty, value != "—" {
                    Text(unit).font(.caption).foregroundStyle(Theme.dim).lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

enum ChipKind { case neutral, strong, warn, bad }

/// Glass badges share a material while keeping the status legible.
struct Chip: View {
    @Environment(\.appAppearance) private var appearance
    var text: String
    var kind: ChipKind = .neutral
    var icon: String?

    var body: some View {
        let content = HStack(spacing: 5) {
            if let icon = icon { Image(systemName: icon).font(.caption2) }
            Text(L10n.text(text)).font(.caption).fontWeight(.medium)
        }
        .padding(.vertical, 6).padding(.horizontal, 12)

        return content
            .foregroundStyle(labelColor)
            .appGlass(in: Capsule(), accented: kind == .strong)
    }

    private var labelColor: Color {
        switch kind {
        case .strong: appearance.accent.color
        case .neutral: Theme.ink
        case .warn: Theme.warn
        case .bad: Theme.bad
        }
    }
}

/// Icon + title header inside a card.
struct SectionHeader: View {
    var icon: String
    var title: String
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundStyle(.tint)
            Text(L10n.text(title)).font(.headline)
            Spacer()
        }
    }
}

/// Title above a group of cards on the scrolling screens.
struct GroupTitle: View {
    var title: String
    var detail: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(L10n.text(title)).font(.title3.weight(.semibold))
            Spacer()
            if let detail = detail {
                Text(L10n.text(detail)).font(.footnote).foregroundStyle(Theme.dim)
            }
        }
        .padding(.horizontal, 4)
        .padding(.top, 10)
    }
}

/// Square quick control (tail light, lock…) on a native glass button.
struct ControlTile: View {
    @Environment(\.appAppearance) private var appearance
    var icon: String
    var title: String
    var isOn: Bool?
    var busy = false
    var onText = "On"
    var offText = "Off"
    var action: () -> Void

    var body: some View {
        let on = isOn == true
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: icon)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(isOn == nil ? Theme.dim : appearance.accent.color)
                        .contentTransition(.symbolEffect(.replace))
                    Spacer()
                    if busy { ProgressView().controlSize(.small) }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.text(title)).font(.subheadline.weight(.semibold))
                    Text(isOn.map { L10n.text($0 ? onText : offText) } ?? "—")
                        .font(.caption)
                        .foregroundStyle(on ? appearance.accent.color : Theme.dim)
                }
            }
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 8)
        }
        .glassButton()
        .buttonBorderShape(.roundedRectangle)
        .disabled(isOn == nil)
        .animation(.easeInOut(duration: 0.2), value: on)
        .sensoryFeedback(.selection, trigger: on)
        .accessibilityValue(isOn.map { L10n.text($0 ? onText : offText) } ?? L10n.text("Unknown"))
    }
}

/// P / D / S / X speed-mode switch on a Liquid Glass capsule.
struct ModeSelector: View {
    @Environment(\.appAppearance) private var appearance
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let current: Int?
    var enabled = true
    let onSelect: (RidingMode) -> Void
    @Namespace private var selection

    var body: some View {
        GlassEffectContainer(spacing: 0) {
            HStack(spacing: 4) {
                ForEach(RidingMode.allCases) { mode in
                    segment(mode)
                }
            }
            .padding(4)
        }
        .appGlass(in: Capsule())
        .opacity(enabled ? 1 : 0.55)
        .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: current)
        .sensoryFeedback(.selection, trigger: current)
    }

    private func segment(_ mode: RidingMode) -> some View {
        let selected = current == mode.rawValue
        return Button { onSelect(mode) } label: {
            VStack(spacing: 1) {
                Text(mode.letter).font(.system(.title3, design: .rounded).weight(.heavy))
                Text(L10n.text(mode.title)).font(.caption2.weight(.semibold))
            }
            .foregroundStyle(selected ? appearance.accent.color : Theme.ink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background {
                if selected {
                    Color.clear
                        .appGlass(in: Capsule(), interactive: true, accented: true)
                        .glassEffectID("selection", in: selection)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel("\(L10n.text(mode.title)) mode")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Icon + title (+ optional explanation) used by the settings rows.
struct RowLabel: View {
    var title: String
    var subtitle: String?
    var icon: String
    var busy = false
    var localizesTitle = true

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(.tint)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(localizesTitle ? L10n.text(title) : title)
                    if busy { ProgressView().controlSize(.mini) }
                }
                if let subtitle = subtitle {
                    Text(L10n.text(subtitle)).font(.caption).foregroundStyle(Theme.dim)
                }
            }
        }
    }
}

/// Bluetooth signal strength as three bars.
struct SignalBars: View {
    @Environment(\.appAppearance) private var appearance
    var rssi: Int

    var body: some View {
        let level = rssi > -60 ? 3 : (rssi > -75 ? 2 : 1)
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(1...3, id: \.self) { i in
                RoundedRectangle(cornerRadius: 1)
                    .fill(i <= level ? appearance.accent.color : Theme.faint)
                    .frame(width: 4, height: CGFloat(4 + i * 4))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Signal \(level) of 3")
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

/// Number formatting shared by the screens.
enum Fmt {
    static func range(_ distance: Double?) -> String {
        num(distance, decimals: (distance ?? 0) < 10 ? 1 : 0)
    }

    /// "12" or "12.5" — at most one decimal, none when whole.
    static func num(_ v: Double?, decimals: Int = 1) -> String {
        guard let v = v, v.isFinite else { return "—" }
        return v.formatted(.number.precision(.fractionLength(0...decimals)).locale(L10n.locale))
    }

    static func whole(_ v: Double?) -> String {
        guard let v = v, v.isFinite else { return "—" }
        return v.formatted(.number.precision(.fractionLength(0)).locale(L10n.locale))
    }

    static func percent(_ v: Double?) -> String {
        guard let v = v, (0...100).contains(v) else { return "—" }
        return (v / 100).formatted(.percent.precision(.fractionLength(0)).locale(L10n.locale))
    }

    /// 125 → "2h 05m", 24 → "24 min".
    static func minutes(_ m: Double) -> String {
        let total = Int(m.rounded())
        if total >= 60 { return L10n.format("%lld h %02lld min", Int64(total / 60), Int64(total % 60)) }
        return L10n.format("%lld min", Int64(total))
    }

    static func ago(_ date: Date) -> String {
        date.formatted(.relative(presentation: .named).locale(L10n.locale))
    }

    static func date(_ comps: DateComponents?) -> String? {
        guard let comps = comps, let date = Calendar(identifier: .gregorian).date(from: comps) else { return nil }
        return date.formatted(date: .abbreviated, time: .shortened)
    }

    /// "250618" (YYMMDD) or "20260811" (YYYYMMDD), as the scooter stores dates.
    static func ymd(_ raw: String?) -> String? {
        guard let s = raw?.trimmingCharacters(in: .whitespaces), s.allSatisfy({ $0.isNumber }) else { return nil }
        let d = Array(s)
        func part(_ r: Range<Int>) -> Int { Int(String(d[r])) ?? 0 }
        var comps = DateComponents()
        switch d.count {
        case 8: comps.year = part(0..<4); comps.month = part(4..<6); comps.day = part(6..<8)
        case 6: comps.year = 2000 + part(0..<2); comps.month = part(2..<4); comps.day = part(4..<6)
        default: return nil
        }
        guard let date = Calendar(identifier: .gregorian).date(from: comps) else { return nil }
        return date.formatted(date: .abbreviated, time: .omitted)
    }
}
