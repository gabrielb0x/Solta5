import Solta5Core
import SwiftUI

/// The tab bar's bottom accessory — like Music's mini player: which scooter, how much
/// battery, and cruise control one tap away from any tab. Tapping it opens Home.
/// Kept free of @State: the system may rebuild it when the tab bar changes size.
struct ScooterAccessory: View {
    @ObservedObject var model: AppModel
    @Environment(\.appAppearance) private var appearance
    @Environment(\.tabViewBottomAccessoryPlacement) private var placement

    private var compact: Bool { placement == .inline }
    private var profile: ScooterProfile? { model.activeProfile }

    var body: some View {
        HStack(spacing: 10) {
            Button { model.tab = .home } label: {
                HStack(spacing: 10) {
                    leading
                        .frame(width: 26)
                        .accessibilityHidden(true)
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
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Open Home")
            RideCaptureBadge(archive: model.rideArchive, openTrips: model.showTrips)
            trailing
        }
        .padding(.horizontal, compact ? 10 : 16)
        .accessibilityElement(children: .contain)
    }

    // MARK: - Pieces

    @ViewBuilder
    private var leading: some View {
        switch model.phase {
        case .connecting, .login:
            ProgressView().controlSize(.small)
        case .ready:
            Image(systemName: Theme.batterySymbol(model.num("1.2"), charging: (model.num("3.10") ?? 0) != 0))
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.batteryColor(model.num("1.2"), accent: appearance.accent.color))
        default:
            Image(systemName: profile == nil && model.pendingLtmkHex == nil ? "plus.circle" : "scooter")
                .font(.body.weight(.semibold))
                .foregroundStyle(appearance.accent.color)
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
                            .foregroundStyle(appearance.accent.color)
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
            }
            .buttonStyle(.glassProminent)
            .controlSize(.small)
        }
    }

    private var cruiseButton: some View {
        let on = model.cruiseOn == true
        return Button {
            if let current = model.cruiseOn { model.setCruise(!current) }
        } label: {
            Image(systemName: "gauge.with.dots.needle.50percent")
                .font(.body.weight(.semibold))
                .foregroundStyle(on ? appearance.accent.inkOnColor : appearance.accent.color)
                .frame(width: 34, height: 34)
                .background {
                    if on {
                        Circle().fill(appearance.accent.fillColor)
                            .overlay { Circle().strokeBorder(appearance.accent.color.opacity(0.45)) }
                    }
                }
        }
        .buttonStyle(.plain)
        .disabled(model.cruiseOn == nil || model.busyKeys.contains(AppModel.cruiseKey))
        .animation(.easeInOut(duration: 0.2), value: on)
        .accessibilityLabel(on ? "Cruise control on" : "Cruise control off")
        .accessibilityHint(on ? "Double-tap to turn it off." : "Double-tap to turn it on.")
    }

    // MARK: - Text

    private var batteryText: String {
        let pct = Fmt.percent(model.num("1.2"))
        let range = model.num("1.7").map { "\(Fmt.num($0)) \(model.distanceUnit)" }
        return [pct, range].compactMap { $0 }.joined(separator: " · ")
    }

    private var title: String {
        switch model.phase {
        case .ready:
            return compact ? batteryText : (profile?.name ?? L10n.text("Scooter"))
        case .connecting:
            return L10n.text("Connecting…")
        case .login:
            return L10n.text("Secure login…")
        default:
            if let p = profile { return p.name }
            return L10n.text(model.pendingLtmkHex != nil ? "Key ready" : "Add your scooter")
        }
    }

    private var subtitle: String? {
        switch model.phase {
        case .ready:
            var parts = [batteryText]
            if model.cruiseOn == true { parts.append(L10n.text("Cruise on")) }
            if model.isLocked == true { parts.append(L10n.text("Locked")) }
            return parts.joined(separator: " · ")
        case .connecting, .login:
            return profile?.name
        default:
            guard let p = profile else {
                return L10n.text(model.pendingLtmkHex != nil ? "Switch your scooter on nearby" : "Sign in to Xiaomi to get started")
            }
            if model.nearbyDevice(for: p) != nil { return L10n.text("Nearby") }
            if model.phase == .error { return L10n.text("Couldn't connect — will retry") }
            if let snap = p.snapshot, let battery = snap.battery {
                return L10n.format("Not in range · %@ %@", Fmt.percent(battery), Fmt.ago(snap.updated))
            }
            return L10n.text("Not in range")
        }
    }
}

private struct RideCaptureBadge: View {
    @ObservedObject var archive: RideArchiveController
    @Environment(\.appAppearance) private var appearance
    let openTrips: () -> Void

    var body: some View {
        if archive.recordingState == .recording {
            badge("Capturing ride", icon: "record.circle.fill", color: Theme.bad)
        } else if archive.recordingState == .paused {
            badge("Capture paused", icon: "pause.circle", color: Theme.warn)
        } else if !archive.drafts.isEmpty {
            badge("Recent rides", icon: "tray.fill", color: appearance.accent.color)
        }
    }

    private func badge(_ title: LocalizedStringKey, icon: String, color: Color) -> some View {
        Button(action: openTrips) {
            Label(title, systemImage: icon)
                .labelStyle(.iconOnly)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(color)
                .frame(width: 32, height: 34)
        }
        .buttonStyle(.plain)
    }
}
