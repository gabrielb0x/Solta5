import Solta5Core
import SwiftUI

/// Full-screen, handlebar-mounted ride view: big speed, essentials, cruise, hold-to-lock.
struct RideModeView: View {
    @EnvironmentObject var model: AppModel
    @State private var holdProgress = 0.0
    @State private var pinForUnlock = false

    private func num(_ key: String) -> Double? { model.properties[key]?.num }

    var body: some View {
        ZStack {
            Theme.background
            VStack(spacing: 10) {
                HStack {
                    Button { model.setRideMode(false) } label: {
                        Image(systemName: "chevron.down").font(.headline).padding(12).glassCard(cornerRadius: 14)
                    }
                    .buttonStyle(.plain)
                    Spacer()
                    if let mode = model.properties["1.1"]?.text, mode != "empty", mode != "unavailable" {
                        Chip(text: strip(mode), kind: .strong)
                    }
                }
                .padding(.horizontal, 20)

                if let fault = num("1.8"), fault != 0 {
                    Label("FAULT \(Int(fault))", systemImage: "exclamationmark.triangle.fill")
                        .font(.headline).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(10)
                        .background(Theme.bad, in: RoundedRectangle(cornerRadius: 14))
                        .padding(.horizontal, 20)
                }

                Spacer()
                VStack(spacing: -6) {
                    Text(num("2.1").map { speedStr($0) } ?? "—")
                        .font(.system(size: 132, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text("km/h").font(.title3).foregroundStyle(Theme.dim)
                }
                Spacer()

                cruiseButton.padding(.horizontal, 20)

                HStack(spacing: 12) {
                    bigStat("Battery", num("1.2").map { "\(Int($0.rounded()))%" } ?? "—", Theme.batteryColor(num("1.2")))
                    bigStat("Range", num("1.7").map { String(format: "%.1f km", $0) } ?? "—", Theme.ink)
                }
                .padding(.horizontal, 20)
                HStack(spacing: 12) {
                    bigStat("Trip", num("1.9").map { String(format: "%.1f km", $0) } ?? "—", Theme.ink)
                    bigStat("Time", model.properties["2.8"]?.text ?? "—", Theme.ink)
                }
                .padding(.horizontal, 20)

                lockButton
                    .padding(.horizontal, 20).padding(.bottom, 20)
            }
            .padding(.top, 12)
        }
        .sheet(isPresented: $pinForUnlock) {
            PinEntrySheet(title: "Unlock scooter") { pin in
                if model.verifyPin(pin) { model.setLocked(false); return true }
                return false
            }
        }
    }

    private var cruiseButton: some View {
        let on = model.cruiseOn
        let active = on == true
        let busy = model.busyKeys.contains(AppModel.cruiseKey)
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
            .background {
                if active {
                    RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white)
                } else {
                    Color.clear.glassCard(cornerRadius: 20)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(on == nil || busy)
        .sensoryFeedback(.selection, trigger: active)
    }

    private func bigStat(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Text(label).font(.caption).foregroundStyle(Theme.dim)
            Text(value).font(.system(.title, design: .rounded)).fontWeight(.semibold).foregroundStyle(color).monospacedDigit()
        }
        .frame(maxWidth: .infinity).padding(.vertical, 16).glassCard()
    }

    @ViewBuilder
    private var lockButton: some View {
        if let locked = num("2.2") {
            let isLocked = locked != 0
            ZStack {
                RoundedRectangle(cornerRadius: 20).fill(Theme.faint)
                RoundedRectangle(cornerRadius: 20)
                    .trim(from: 0, to: holdProgress)
                    .stroke(isLocked ? Theme.warn : Theme.ink, lineWidth: 3)
                Label(isLocked ? "Hold to unlock" : "Hold to lock",
                      systemImage: isLocked ? "lock.fill" : "lock.open.fill")
                    .font(.headline).foregroundStyle(isLocked ? Theme.warn : Theme.ink)
            }
            .frame(height: 64)
            .contentShape(RoundedRectangle(cornerRadius: 20))
            .gesture(
                LongPressGesture(minimumDuration: 0.8)
                    .onChanged { _ in withAnimation(.linear(duration: 0.8)) { holdProgress = 1 } }
                    .onEnded { _ in
                        holdProgress = 0
                        // the hold gesture is the explicit safeguard here
                        if isLocked, model.hasPin { pinForUnlock = true } else { model.setLocked(!isLocked) }
                    }
            )
            .simultaneousGesture(DragGesture(minimumDistance: 0).onEnded { _ in withAnimation { holdProgress = 0 } })
        }
    }

    private func speedStr(_ v: Double) -> String { v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v) }
    private func strip(_ s: String) -> String { s.replacingOccurrences(of: #" \(raw.*\)"#, with: "", options: .regularExpression) }
}
