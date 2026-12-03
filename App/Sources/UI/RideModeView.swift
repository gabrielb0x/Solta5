import Solta5Core
import SwiftUI

/// Full-screen ride view with larger readings and the same scooter controls.
struct RideModeView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.appAppearance) private var appearance
    @Environment(\.dynamicTypeSize) private var dynamicType
    @State private var holdProgress = 0.0
    @State private var pinForUnlock = false

    var body: some View {
        ZStack {
            Theme.background
            VStack(spacing: 8) {
                topBar.padding(.horizontal, 20)
                ScrollView {
                    GlassEffectContainer(spacing: 8) {
                        VStack(spacing: 12) {
                            if let fault = model.num("1.8"), fault != 0 {
                                FaultBanner(code: Int(fault))
                            }
                            telemetry
                            modeStrip
                            if appearance.rideTrip { stats }
                            cruiseButton
                            lockButton
                        }
                        .frame(maxWidth: 710)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity)
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .padding(.top, 8)
        }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .sheet(isPresented: $pinForUnlock) {
            PinEntrySheet(title: "Unlock scooter") { pin in
                if model.verifyPin(pin) { model.setLocked(false); return true }
                return false
            }
        }
    }

    // MARK: - Pieces

    private var topBar: some View {
        let charge = model.num("1.2")
        let charging = (model.num("3.10") ?? 0) != 0
        return HStack {
            Button { model.setRideMode(false) } label: {
                Image(systemName: "chevron.down")
                    .font(.headline)
                    .frame(width: 28, height: 28)
            }
            .glassButton()
            .buttonBorderShape(.circle)
            .accessibilityLabel("Close ride mode")
            Spacer()
            HStack(spacing: 6) {
                Image(systemName: Theme.batterySymbol(charge, charging: charging))
                Text(Fmt.percent(charge)).monospacedDigit()
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.batteryColor(charge, accent: appearance.accent.color))
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .appGlass(in: Capsule())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Battery")
            .accessibilityValue(Fmt.percent(charge))
        }
    }

    private var telemetry: some View {
        let layout = dynamicType.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 14))
        return VStack(alignment: .leading, spacing: 14) {
            layout {
                LiveSpeedValue(live: model.liveTelemetry, unit: model.speedUnit, large: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if appearance.ridePower {
                    LiveWattsValue(live: model.liveTelemetry, compact: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            if appearance.rideHeating {
                Divider()
                LiveMotorHeating(live: model.liveTelemetry)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(14)
    }

    /// Speed mode — tappable here too, so it can be switched mid-ride.
    private var modeStrip: some View {
        let current = model.intValue(AppModel.modeKey)
        return HStack(spacing: 18) {
            ForEach(RidingMode.allCases) { mode in
                let selected = current == mode.rawValue
                Button { model.set(AppModel.modeKey, to: mode.rawValue) } label: {
                    Text(mode.letter)
                        .font(.system(.title3, design: .rounded).weight(.heavy))
                        .foregroundStyle(selected ? appearance.accent.inkOnColor : Theme.dim)
                        .frame(width: 40, height: 40)
                        .background {
                            if selected {
                                Circle().fill(appearance.accent.fillColor)
                                    .overlay { Circle().strokeBorder(appearance.accent.color.opacity(0.45)) }
                            }
                        }
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(mode.title) mode")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(4)
        .appGlass(in: Capsule())
        .disabled(current == nil)
        .sensoryFeedback(.selection, trigger: current)
    }

    private var stats: some View {
        let layout = dynamicType.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        return layout {
            MetricTile(title: "Range", value: Fmt.num(model.num("1.7")), unit: model.distanceUnit)
            MetricTile(title: "Trip", value: Fmt.num(model.num("1.9")), unit: model.distanceUnit)
            MetricTile(title: "Ride time", value: model.properties["2.8"]?.text ?? "—")
        }
        .card(14)
    }

    private var cruiseButton: some View {
        let on = model.cruiseOn
        let active = on == true
        let busy = model.busyKeys.contains(AppModel.cruiseKey)
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        let foreground = active ? appearance.accent.inkOnColor : appearance.accent.color
        return Button {
            if let on = on { model.setCruise(!on) }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "gauge.with.dots.needle.50percent").font(.title2)
                Text("Cruise").font(.title3.weight(.bold))
                Spacer()
                if busy {
                    ProgressView().tint(foreground)
                } else {
                    Text(on == nil ? "—" : (active ? "ON" : "OFF")).font(.title3.weight(.heavy))
                }
            }
            .foregroundStyle(foreground)
            .padding(.horizontal, 20)
            .frame(height: 64)
            .background {
                if active {
                    shape.fill(appearance.accent.fillColor)
                        .overlay { shape.strokeBorder(appearance.accent.color.opacity(0.45)) }
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .appGlass(in: shape, interactive: true)
        .disabled(on == nil)
        .sensoryFeedback(.selection, trigger: active)
        .accessibilityValue(active ? "On" : "Off")
    }

    @ViewBuilder
    private var lockButton: some View {
        if let locked = model.isLocked {
            let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
            ZStack {
                shape.trim(from: 0, to: holdProgress)
                    .stroke(locked ? Theme.warn : appearance.accent.color, lineWidth: 3)
                Label(locked ? "Hold to unlock" : "Hold to lock",
                      systemImage: locked ? "lock.fill" : "lock.open.fill")
                    .font(.headline)
                    .foregroundStyle(locked ? Theme.warn : appearance.accent.color)
            }
            .frame(height: 60)
            .contentShape(shape)
            .glassControl()
            .gesture(
                LongPressGesture(minimumDuration: 0.8)
                    .onChanged { _ in withAnimation(.linear(duration: 0.8)) { holdProgress = 1 } }
                    .onEnded { _ in
                        holdProgress = 0
                        // the hold gesture is the explicit safeguard here
                        if locked, model.hasPin { pinForUnlock = true } else { model.setLocked(!locked) }
                    }
            )
            .simultaneousGesture(DragGesture(minimumDistance: 0).onEnded { _ in withAnimation { holdProgress = 0 } })
            .sensoryFeedback(.impact, trigger: locked)
            .accessibilityLabel(locked ? "Unlock" : "Lock")
            .accessibilityAction { if locked, model.hasPin { pinForUnlock = true } else { model.setLocked(!locked) } }
        }
    }
}
