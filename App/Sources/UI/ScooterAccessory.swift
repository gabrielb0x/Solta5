import Solta5Core
import SwiftUI

/// The tab bar's bottom accessory — like Music's mini player: which scooter, how much
/// battery, and cruise control one tap away from any tab. Tapping it opens Home.
/// Kept free of @State: the system may rebuild it when the tab bar changes size.
struct ScooterAccessory: View {
    @ObservedObject var model: AppModel
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    private var compact: Bool { placement == .inline }
    private var profile: ScooterProfile? { model.activeProfile }

    var body: some View {
        HStack(spacing: 10) {
            leading
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                if !compact, let subtitle = subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 4)
            trailing
        }
        .padding(.horizontal, compact ? 10 : 16)
        .contentShape(Rectangle())
        .onTapGesture { model.tab = .home }
        .accessibilityElement(children: .contain)
    }

    // MARK: - Pieces

    @ViewBuilder
    private var leading: some View {
        switch model.phase {
        case .connecting, .login:
            ProgressView().controlSize(.small)
        case .ready:
            Image(systemName: batterySymbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.batteryColor(model.num("1.2")))
        default:
            Image(systemName: profile == nil && model.pendingLtmkHex == nil ? "plus.circle" : "scooter")
                .font(.body.weight(.semibold))
        }
    }

    @ViewBuilder
    private var trailing: some View {
        if model.phase == .ready {
            HStack(spacing: 6) {
                cruiseButton
                if !compact {
                    Button { model.setRideMode(true) } label: {
                        Image(systemName: "speedometer")
                            .font(.body.weight(.semibold))
                            .frame(width: 34, height: 34)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Ride mode")
                }
            }
        } else if model.phase == .idle || model.phase == .error, let p = profile, model.nearbyDevice(for: p) != nil {
            Button { Task { await model.connect(profile: p) } } label: {
                Text("Connect")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.black)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color.white))
            }
            .buttonStyle(.plain)
        }
    }

    private var cruiseButton: some View {
        let on = model.cruiseOn == true
        return Button {
            if let current = model.cruiseOn { model.setCruise(!current) }
        } label: {
            Image(systemName: "gauge.with.dots.needle.50percent")
                .font(.body.weight(.semibold))
                .foregroundStyle(on ? Color.black : Theme.ink)
                .frame(width: 34, height: 34)
                .background { if on { Circle().fill(Color.white) } }
        }
        .buttonStyle(.plain)
        .disabled(model.cruiseOn == nil || model.busyKeys.contains(AppModel.cruiseKey))
        .animation(.easeInOut(duration: 0.2), value: on)
        .accessibilityLabel(on ? "Cruise control on" : "Cruise control off")
        .accessibilityHint("Double-tap to switch it \(on ? "off" : "on").")
    }

    // MARK: - Text

    private var batteryText: String {
        let pct = model.num("1.2").map { "\(Int($0.rounded()))%" } ?? "—"
        let range = model.num("1.7").map { "\(Fmt.num($0)) \(model.distanceUnit)" }
        return [pct, range].compactMap { $0 }.joined(separator: " · ")
    }

    private var title: String {
        switch model.phase {
        case .ready:
            return compact ? batteryText : (profile?.name ?? "Scooter")
        case .connecting:
            return "Connecting…"
        case .login:
            return "Secure login…"
        default:
            if let p = profile { return p.name }
            return model.pendingLtmkHex != nil ? "Key ready" : "Add your scooter"
        }
    }

    private var subtitle: String? {
        switch model.phase {
        case .ready:
            var parts = [batteryText]
            if model.cruiseOn == true { parts.append("Cruise on") }
            if model.isLocked == true { parts.append("Locked") }
            return parts.joined(separator: " · ")
        case .connecting, .login:
            return profile?.name
        default:
            guard let p = profile else {
                return model.pendingLtmkHex != nil ? "Switch your scooter on nearby" : "Sign in to Xiaomi to get started"
            }
            if model.nearbyDevice(for: p) != nil { return "Nearby" }
            if model.phase == .error { return "Couldn't connect — will retry" }
            if let snap = p.snapshot, let battery = snap.battery {
                return "Not in range · \(Int(battery.rounded()))% \(Fmt.ago(snap.updated))"
            }
            return "Not in range"
        }
    }

    private var batterySymbol: String {
        if (model.num("3.10") ?? 0) != 0 { return "battery.100percent.bolt" }
        guard let p = model.num("1.2") else { return "battery.0percent" }
        if p >= 88 { return "battery.100percent" }
        if p >= 63 { return "battery.75percent" }
        if p >= 38 { return "battery.50percent" }
        if p >= 13 { return "battery.25percent" }
        return "battery.0percent"
    }
}
