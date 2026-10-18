import SwiftUI
import Solta5Core

/// Full-screen, handlebar-mounted ride view: big speed, essentials, hold-to-lock.
struct RideModeView: View {
    @EnvironmentObject var model: AppModel
    @State private var holding = false
    @State private var holdProgress = 0.0
    @State private var pinForUnlock = false

    private func num(_ key: String) -> Double? { model.properties[key]?.num }

    var body: some View {
        ZStack {
            Theme.background
            VStack(spacing: 8) {
                HStack {
                    Button { model.setRideMode(false) } label: {
                        Image(systemName: "chevron.down").padding(10).glassCard(cornerRadius: 14)
                    }
                    Spacer()
                    if let mode = model.properties["1.1"]?.text, mode != "empty" {
                        Chip(text: strip(mode), kind: .accent)
                    }
                }
                .padding(.horizontal, 20)

                if let fault = num("1.8"), fault != 0 {
                    Text("⚠ FAULT \(Int(fault))")
                        .font(.headline).foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(10)
                        .background(Theme.bad, in: RoundedRectangle(cornerRadius: 14))
                        .padding(.horizontal, 20)
                }

                Spacer()
                VStack(spacing: -6) {
                    Text(num("2.1").map { speedStr($0) } ?? "—")
                        .font(.system(size: 120, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                    Text("km/h").font(.title3).foregroundStyle(.secondary)
                }
                Spacer()

                HStack(spacing: 12) {
                    bigStat("Battery", num("1.2").map { "\(Int($0.rounded()))%" } ?? "—", Theme.batteryColor(num("1.2")))
                    bigStat("Range", num("1.7").map { String(format: "%.1f km", $0) } ?? "—", .primary)
                }
                .padding(.horizontal, 20)
                HStack(spacing: 12) {
                    bigStat("Trip", num("1.9").map { String(format: "%.1f km", $0) } ?? "—", .primary)
                    bigStat("Time", model.properties["2.8"]?.text ?? "—", .primary)
                }
                .padding(.horizontal, 20)

                lockButton
                    .padding(.horizontal, 20).padding(.bottom, 20)
            }
            .padding(.top, 12)
        }
        .sheet(isPresented: $pinForUnlock) {
            PinEntrySheet(title: "Unlock scooter") { pin in
                if model.verifyPin(pin) { model.writeEnabled = true; model.enqueueToggle(key: "2.2"); return true }
                return false
            }
        }
    }

    private func bigStat(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.system(.title, design: .rounded)).fontWeight(.semibold).foregroundStyle(color)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 16).glassCard()
    }

    @ViewBuilder
    private var lockButton: some View {
        if let locked = num("2.2") {
            let isLocked = locked != 0
            ZStack {
                RoundedRectangle(cornerRadius: 20).fill((isLocked ? Theme.bad : Theme.ok).opacity(0.18))
                RoundedRectangle(cornerRadius: 20)
                    .trim(from: 0, to: holdProgress)
                    .stroke(isLocked ? Theme.bad : Theme.ok, lineWidth: 3)
                Label(isLocked ? "Hold to unlock" : "Hold to lock",
                      systemImage: isLocked ? "lock.fill" : "lock.open.fill")
                    .font(.headline).foregroundStyle(isLocked ? Theme.bad : Theme.ok)
            }
            .frame(height: 64)
            .contentShape(RoundedRectangle(cornerRadius: 20))
            .gesture(
                LongPressGesture(minimumDuration: 0.8)
                    .onChanged { _ in withAnimation(.linear(duration: 0.8)) { holdProgress = 1 } }
                    .onEnded { _ in
                        holdProgress = 0
                        model.writeEnabled = true   // the hold gesture is the explicit safeguard here
                        if isLocked, model.hasPin { pinForUnlock = true }
                        else { model.enqueueToggle(key: "2.2") }
                    }
            )
            .simultaneousGesture(DragGesture(minimumDistance: 0).onEnded { _ in withAnimation { holdProgress = 0 } })
        }
    }

    private func speedStr(_ v: Double) -> String { v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v) }
    private func strip(_ s: String) -> String { s.replacingOccurrences(of: #" \(raw.*\)"#, with: "", options: .regularExpression) }
}
