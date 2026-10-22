import Solta5Core
import SwiftUI

/// Full-screen, handlebar-mounted ride view: big speed, essentials, cruise, hold-to-lock.
/// While it is open the app reads the speed about twice as often.
struct RideModeView: View {
    @EnvironmentObject var model: AppModel
    @State private var holdProgress = 0.0
    @State private var pinForUnlock = false

    var body: some View {
        ZStack {
            Theme.background
            VStack(spacing: 12) {
                topBar
                if let fault = model.num("1.8"), fault != 0 {
                    Label("Fault \(Int(fault)) — \(Catalog.faultLabels[Int(fault)] ?? "unknown")",
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(12)
                        .background(Theme.bad, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                Spacer(minLength: 0)
                speed
                modeStrip
                Spacer(minLength: 0)
                stats
                cruiseButton
                lockButton
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 16)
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
        HStack {
            Button { model.setRideMode(false) } label: {
                Image(systemName: "chevron.down")
                    .font(.headline)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel("Close ride mode")
            Spacer()
            HStack(spacing: 6) {
                Image(systemName: "battery.75percent")
                Text(model.num("1.2").map { "\(Int($0.rounded()))%" } ?? "—").monospacedDigit()
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.batteryColor(model.num("1.2")))
        }
    }

    private var speed: some View {
        let value = model.num(AppModel.speedKey)
        return VStack(spacing: -8) {
            Text(value.map { Fmt.whole($0) } ?? "—")
                .font(.system(size: 150, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .monospacedDigit()
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .contentTransition(.numericText(value: value ?? 0))
                .animation(.snappy(duration: 0.3), value: value)
            Text(model.speedUnit).font(.title3.weight(.medium)).foregroundStyle(Theme.dim)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Speed")
    }

    /// Speed mode — tappable here too, so it can be switched mid-ride.
    private var modeStrip: some View {
        let current = model.intValue(AppModel.modeKey)
        return HStack(spacing: 18) {
            ForEach(RidingMode.allCases) { mode in
                Button { model.set(AppModel.modeKey, to: mode.rawValue) } label: {
                    Text(mode.letter)
                        .font(.system(.title3, design: .rounded).weight(.heavy))
                        .foregroundStyle(current == mode.rawValue ? Color.black : Theme.dim)
                        .frame(width: 40, height: 40)
                        .background { if current == mode.rawValue { Circle().fill(Color.white) } }
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(mode.title) mode")
                .accessibilityAddTraits(current == mode.rawValue ? .isSelected : [])
            }
        }
        .disabled(current == nil)
        .sensoryFeedback(.selection, trigger: current)
    }

    private var stats: some View {
        let unit = model.distanceUnit
        return VStack(spacing: 10) {
            HStack(spacing: 10) {
                bigStat("Range", model.num("1.7").map { "\(Fmt.num($0)) \(unit)" } ?? "—")
                bigStat("Trip", model.num("1.9").map { "\(Fmt.num($0)) \(unit)" } ?? "—")
            }
            HStack(spacing: 10) {
                bigStat("Time", model.properties["2.8"]?.text ?? "—")
                bigStat("Power", model.num("1.6").map { "\(Fmt.whole($0)) W" } ?? "—")
            }
        }
    }

    private func bigStat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(label).font(.caption).foregroundStyle(Theme.dim)
            Text(value)
                .font(.system(.title2, design: .rounded).weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var cruiseButton: some View {
        let on = model.cruiseOn
        let active = on == true
        let busy = model.busyKeys.contains(AppModel.cruiseKey)
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        return Button {
            if let on = on { model.setCruise(!on) }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "gauge.with.dots.needle.50percent").font(.title2)
                Text("Cruise").font(.title3.weight(.bold))
                Spacer()
                if busy {
                    ProgressView().tint(active ? .black : .white)
                } else {
                    Text(on == nil ? "—" : (active ? "ON" : "OFF")).font(.title3.weight(.heavy))
                }
            }
            .foregroundStyle(active ? Color.black : Color.white)
            .padding(.horizontal, 20)
            .frame(height: 64)
            .background { if active { shape.fill(Color.white) } }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: shape)
        .disabled(on == nil)
        .sensoryFeedback(.selection, trigger: active)
        .accessibilityValue(active ? "On" : "Off")
    }

    @ViewBuilder
    private var lockButton: some View {
        if let locked = model.isLocked {
            let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
            ZStack {
                shape.fill(Theme.surface)
                shape.trim(from: 0, to: holdProgress)
                    .stroke(locked ? Theme.warn : Theme.ink, lineWidth: 3)
                Label(locked ? "Hold to unlock" : "Hold to lock",
                      systemImage: locked ? "lock.fill" : "lock.open.fill")
                    .font(.headline)
                    .foregroundStyle(locked ? Theme.warn : Theme.ink)
            }
            .frame(height: 60)
            .contentShape(shape)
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
