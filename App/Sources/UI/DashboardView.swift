import Solta5Core
import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var model: AppModel
    @State private var confirmKey: String?
    @State private var confirmLock: Bool?
    @State private var pinForUnlock = false
    @State private var showEvents = false
    @State private var showSettings = false

    private func p(_ key: String) -> FormattedProperty? { model.properties[key] }
    private func num(_ key: String) -> Double? { model.properties[key]?.num }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                hero
                CruiseCard()
                quickControls
                if let msg = model.controlMessage {
                    Label(msg, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote).foregroundStyle(Theme.warn)
                        .frame(maxWidth: .infinity, alignment: .leading).panel(14)
                }
                ForEach(Catalog.groups, id: \.id) { group in
                    if group.id == "logs" { rideLog } else { groupCard(group) }
                }
                eventsCard
            }
            .padding(16)
        }
        .safeAreaInset(edge: .top) { topBar }
        .confirmationDialog("Change setting?", isPresented: Binding(get: { confirmKey != nil }, set: { if !$0 { confirmKey = nil } })) {
            if let key = confirmKey {
                Button(Catalog.writable[key]?.confirm ?? "Confirm", role: .destructive) { model.enqueueToggle(key: key); confirmKey = nil }
            }
            Button("Cancel", role: .cancel) { confirmKey = nil }
        }
        .confirmationDialog(confirmLock == true ? "Lock the scooter?" : "Unlock the scooter?",
                            isPresented: Binding(get: { confirmLock != nil }, set: { if !$0 { confirmLock = nil } }),
                            titleVisibility: .visible) {
            if let lock = confirmLock {
                Button(lock ? "Lock" : "Unlock") { model.setLocked(lock); confirmLock = nil }
            }
            Button("Cancel", role: .cancel) { confirmLock = nil }
        }
        .sheet(isPresented: $pinForUnlock) {
            PinEntrySheet(title: "Unlock scooter") { pin in
                if model.verifyPin(pin) { model.setLocked(false); return true }
                return false
            }
        }
        .sheet(isPresented: $showSettings) { SettingsSheet() }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 1) {
                Text(model.currentProfile?.name ?? "Scooter").font(.headline)
                HStack(spacing: 5) {
                    Circle().fill(Theme.ink).frame(width: 6, height: 6)
                    Text(model.statusMessage).font(.caption2).foregroundStyle(Theme.dim).lineLimit(1)
                }
            }
            Spacer()
            Button { model.setRideMode(true) } label: { Image(systemName: "gauge.with.dots.needle.67percent") }
            Menu {
                Button { showSettings = true } label: { Label("Settings", systemImage: "gearshape") }
                Toggle(isOn: $model.writeEnabled) { Label("Edit all settings", systemImage: "slider.horizontal.3") }
                Button(role: .destructive) { model.disconnect() } label: { Label("Disconnect", systemImage: "xmark.circle") }
            } label: { Image(systemName: "ellipsis.circle") }
        }
        .font(.title3)
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(Color.black.opacity(0.85))
    }

    // MARK: - Hero

    private var hero: some View {
        VStack(spacing: 16) {
            HStack(alignment: .center, spacing: 20) {
                BatteryRing(pct: num("1.2"), soh: num("3.12"), charging: (num("3.10") ?? 0) != 0)
                chips
                Spacer(minLength: 0)
            }
            let tiles: [(String, Double?, String)] = [
                ("Speed", num("2.1"), "km/h"),
                ("Range", num("1.7"), "km"),
                ("Power", num("1.6"), "W"),
                ("Voltage", num("1.4"), "V"),
                ("Current", num("1.5"), "A"),
            ]
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(tiles.enumerated()), id: \.offset) { _, t in
                        StatTile(label: t.0, value: t.1.map { fmt1($0) } ?? "—", unit: t.2).frame(width: 110)
                    }
                }
            }
        }
        .panel()
    }

    private var chips: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let mode = p("1.1")?.text, mode != "empty", mode != "unavailable" {
                Chip(text: strip(mode), kind: .strong)
            }
            if let locked = num("2.2") {
                Chip(text: locked != 0 ? "Locked" : "Unlocked", kind: locked != 0 ? .warn : .neutral,
                     icon: locked != 0 ? "lock.fill" : "lock.open")
            }
            if (num("2.7") ?? 0) != 0 { Chip(text: "Moving", kind: .neutral, icon: "figure.outdoor.cycle") }
            if let fault = num("1.8") {
                if fault != 0 {
                    Chip(text: "Fault \(Int(fault))", kind: .bad, icon: "exclamationmark.triangle.fill")
                } else {
                    Chip(text: "No faults", kind: .neutral, icon: "checkmark")
                }
            }
        }
    }

    // MARK: - Quick controls

    private var quickControls: some View {
        HStack(spacing: 12) {
            ControlTile(icon: "light.beacon.max", title: "Tail light",
                        isOn: model.isOn(AppModel.tailLightKey),
                        busy: model.busyKeys.contains(AppModel.tailLightKey)) {
                model.setQuick(AppModel.tailLightKey, on: !(model.isOn(AppModel.tailLightKey) ?? false))
            }
            ControlTile(icon: (model.isOn(AppModel.lockKey) ?? false) ? "lock.fill" : "lock.open",
                        title: "Lock",
                        isOn: model.isOn(AppModel.lockKey),
                        busy: model.busyKeys.contains(AppModel.lockKey)) {
                let locked = model.isOn(AppModel.lockKey) ?? false
                if locked && model.hasPin { pinForUnlock = true } else { confirmLock = !locked }
            }
        }
    }

    // MARK: - Groups

    private func groupCard(_ group: Catalog.Group) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(icon: icon(group.id), title: group.title)
            if group.id == "functions" && !model.writeEnabled {
                Text("Read-only. Turn on “Edit all settings” in the ••• menu to change these.")
                    .font(.caption).foregroundStyle(Theme.dim)
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(group.props.indices, id: \.self) { i in
                    propCell("\(group.props[i].0).\(group.props[i].1)")
                }
            }
        }
        .panel()
    }

    @ViewBuilder
    private func propCell(_ key: String) -> some View {
        let prop = p(key)
        let label = Catalog.labels[key] ?? key
        let writable = model.writeEnabled && Catalog.isWritable(key)
        if writable {
            Button { tapWritable(key) } label: {
                PropCardView(prop: prop, label: label, writable: true, busy: model.busyKeys.contains(key))
            }
            .buttonStyle(.plain)
        } else {
            PropCardView(prop: prop, label: label, writable: false, busy: false)
        }
    }

    private func tapWritable(_ key: String) {
        if key == AppModel.lockKey {
            let locked = (num(key) ?? 0) != 0
            if locked && model.hasPin { pinForUnlock = true } else { confirmLock = !locked }
            return
        }
        if Catalog.writable[key]?.confirm != nil {
            confirmKey = key
        } else {
            model.enqueueToggle(key: key)
        }
    }

    private var rideLog: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(icon: "list.clipboard", title: "Ride log")
            let rides = (1...5).flatMap { model.properties["6.\($0)"]?.rides ?? [] }
            if rides.isEmpty {
                Text("No ride records yet.").font(.footnote).foregroundStyle(Theme.dim)
            } else {
                HStack {
                    Text("#").frame(width: 20)
                    Text("Time").frame(maxWidth: .infinity, alignment: .leading)
                    Text("Distance").frame(maxWidth: .infinity, alignment: .leading)
                    Text("Avg").frame(maxWidth: .infinity, alignment: .leading)
                    Text("Top").frame(maxWidth: .infinity, alignment: .leading)
                }
                .font(.caption2).foregroundStyle(Theme.dim)
                ForEach(Array(rides.enumerated()), id: \.offset) { idx, r in
                    HStack {
                        Text("\(idx + 1)").font(.caption).foregroundStyle(Theme.dim).frame(width: 20)
                        Text(r.dur).frame(maxWidth: .infinity, alignment: .leading)
                        Text(r.dist).frame(maxWidth: .infinity, alignment: .leading)
                        Text(r.avg).frame(maxWidth: .infinity, alignment: .leading)
                        Text(r.top).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .font(.caption).monospacedDigit().padding(.vertical, 4)
                    if idx < rides.count - 1 { Divider().overlay(Theme.hairline) }
                }
            }
        }
        .panel()
    }

    private var eventsCard: some View {
        DisclosureGroup(isExpanded: $showEvents) {
            VStack(alignment: .leading, spacing: 3) {
                ForEach(model.events.suffix(40)) { e in
                    HStack(alignment: .top, spacing: 8) {
                        Text(e.time).font(.caption2).foregroundStyle(Theme.dim).monospacedDigit()
                        Text(e.message).font(.caption2)
                    }
                }
            }.frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
        } label: {
            SectionHeader(icon: "terminal", title: "Activity")
        }
        .tint(Theme.ink)
        .panel()
    }

    // MARK: - helpers

    private func icon(_ id: String) -> String {
        switch id {
        case "ride": return "figure.outdoor.cycle"
        case "battery": return "bolt.fill"
        case "functions": return "slider.horizontal.3"
        case "identity": return "cpu"
        default: return "circle"
        }
    }

    private func strip(_ s: String) -> String {
        s.replacingOccurrences(of: #" \(raw.*\)"#, with: "", options: .regularExpression)
    }

    private func fmt1(_ v: Double) -> String {
        v == v.rounded() ? String(Int(v)) : String(format: "%.1f", v)
    }
}

/// The headline control: cruise control on/off, straight from the dashboard.
struct CruiseCard: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        let on = model.cruiseOn
        let busy = model.busyKeys.contains(AppModel.cruiseKey)
        let active = on == true
        Button {
            if let on = on { model.setCruise(!on) }
        } label: {
            HStack(spacing: 16) {
                Image(systemName: "gauge.with.dots.needle.50percent")
                    .font(.system(size: 30, weight: .semibold))
                    .frame(width: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Cruise control").font(.title3.weight(.bold))
                    Text(subtitle(on: on, busy: busy))
                        .font(.footnote)
                        .foregroundStyle(active ? Color.black.opacity(0.65) : Theme.dim)
                    if model.autoCruise {
                        Label("Turns on automatically when connected", systemImage: "bolt.badge.automatic")
                            .font(.caption2)
                            .foregroundStyle(active ? Color.black.opacity(0.55) : Theme.dim)
                    }
                }
                Spacer(minLength: 8)
                if busy {
                    ProgressView().tint(active ? .black : .white)
                } else {
                    Text(on == nil ? "—" : (active ? "ON" : "OFF"))
                        .font(.system(.headline, design: .rounded).weight(.heavy))
                        .padding(.vertical, 8).padding(.horizontal, 14)
                        .background(Capsule().fill(active ? Color.black : Color.white))
                        .foregroundStyle(active ? Color.white : Color.black)
                }
            }
            .foregroundStyle(active ? Color.black : Theme.ink)
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                if active {
                    RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white)
                } else {
                    Color.clear.glassCard()
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(on == nil || busy)
        .animation(.easeInOut(duration: 0.25), value: active)
        .sensoryFeedback(.selection, trigger: active)
    }

    private func subtitle(on: Bool?, busy: Bool) -> String {
        if busy { return "Sending to the scooter…" }
        switch on {
        case true?: return "On — hold the throttle steady for ~5 s to lock your speed."
        case false?: return "Off — tap to turn it on."
        default: return "Reading the scooter…"
        }
    }
}

struct PropCardView: View {
    let prop: FormattedProperty?
    let label: String
    let writable: Bool
    let busy: Bool

    private var valueColor: Color {
        if prop?.text == "off" || prop?.text == "unavailable" { return Theme.dim }
        return Theme.ink
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(.caption).foregroundStyle(Theme.dim).lineLimit(1)
                Spacer()
                if busy {
                    ProgressView().controlSize(.mini)
                } else if writable {
                    Image(systemName: "hand.tap").font(.caption2).foregroundStyle(Theme.dim)
                }
            }
            Text(prop?.text ?? "—")
                .font(prop.map { $0.text.count > 14 ? .footnote : .callout } ?? .callout)
                .fontWeight(.medium).foregroundStyle(valueColor).lineLimit(2)
        }
        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        .padding(12)
        .glassCard(cornerRadius: 16)
        .overlay(writable ? RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.ink.opacity(0.5), lineWidth: 1) : nil)
    }
}
