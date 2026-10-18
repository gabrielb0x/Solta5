import SwiftUI
import Solta5Core

struct DashboardView: View {
    @EnvironmentObject var model: AppModel
    @State private var confirmKey: String?
    @State private var pinForKey: String?
    @State private var showEvents = false
    @State private var showSettings = false

    private func p(_ key: String) -> FormattedProperty? { model.properties[key] }
    private func num(_ key: String) -> Double? { model.properties[key]?.num }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                hero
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
        .sheet(item: Binding(get: { pinForKey.map { IdentifiedKey(key: $0) } }, set: { pinForKey = $0?.key })) { item in
            PinEntrySheet(title: "Unlock scooter") { pin in
                if model.verifyPin(pin) { model.enqueueToggle(key: item.key); return true }
                return false
            }
        }
        .sheet(isPresented: $showSettings) { SettingsSheet() }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "scooter").foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 0) {
                Text(model.currentProfile?.name ?? "Scooter").font(.headline)
                Text(model.statusMessage).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            Button { model.writeEnabled.toggle() } label: {
                Image(systemName: model.writeEnabled ? "lock.open.fill" : "lock.fill")
                    .foregroundStyle(model.writeEnabled ? Theme.warn : .secondary)
            }
            Button { model.setRideMode(true) } label: { Image(systemName: "gauge.with.dots.needle.67percent") }
            Menu {
                Button { showSettings = true } label: { Label("Settings", systemImage: "gearshape") }
                Button(role: .destructive) { model.disconnect() } label: { Label("Disconnect", systemImage: "xmark.circle") }
            } label: { Image(systemName: "ellipsis.circle") }
        }
        .font(.title3)
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    // MARK: - Hero

    private var hero: some View {
        VStack(spacing: 16) {
            HStack(alignment: .center, spacing: 20) {
                BatteryRing(pct: num("1.2"), soh: num("3.12"))
                VStack(alignment: .leading, spacing: 8) {
                    chips
                }
                Spacer(minLength: 0)
            }
            let tiles: [(String, Double?, String)] = [
                ("Avg speed", num("2.1"), "km/h"),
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
            if let mode = p("1.1")?.text, mode != "empty" {
                Chip(text: strip(mode), kind: .accent)
            }
            if let locked = num("2.2") {
                Chip(text: locked != 0 ? "Locked" : "Unlocked", kind: locked != 0 ? .bad : .ok)
            }
            HStack(spacing: 8) {
                if (num("2.7") ?? 0) != 0 { Chip(text: "Moving", kind: .ok) }
                if (num("3.10") ?? 0) != 0 { Chip(text: "Charging", kind: .warn) }
            }
            if let fault = num("1.8") {
                Chip(text: fault != 0 ? "Fault \(Int(fault))" : "No faults", kind: fault != 0 ? .bad : .ok)
            }
        }
    }

    // MARK: - Groups

    private func groupCard(_ group: Catalog.Group) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(icon: icon(group.id), title: group.title)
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
            Button { tapWritable(key) } label: { PropCardView(prop: prop, label: label, writable: true) }
                .buttonStyle(.plain)
        } else {
            PropCardView(prop: prop, label: label, writable: false)
        }
    }

    private func tapWritable(_ key: String) {
        // Unlocking a locked scooter can require the app PIN.
        if key == "2.2", (num("2.2") ?? 0) != 0, model.hasPin {
            pinForKey = key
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
                Text("No ride records yet.").font(.footnote).foregroundStyle(.secondary)
            } else {
                ForEach(Array(rides.enumerated()), id: \.offset) { idx, r in
                    HStack {
                        Text("\(idx + 1)").font(.caption).foregroundStyle(.secondary).frame(width: 20)
                        Text(r.dur).frame(maxWidth: .infinity, alignment: .leading)
                        Text(r.dist).frame(maxWidth: .infinity, alignment: .leading)
                        Text(r.avg).frame(maxWidth: .infinity, alignment: .leading)
                        Text(r.top).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .font(.caption).padding(.vertical, 4)
                    if idx < rides.count - 1 { Divider().opacity(0.25) }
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
                        Text(e.time).font(.caption2).foregroundStyle(.secondary)
                        Text(e.message).font(.caption2)
                    }
                }
            }.frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
        } label: {
            SectionHeader(icon: "terminal", title: "Activity")
        }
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

struct IdentifiedKey: Identifiable { let key: String; var id: String { key } }

struct PropCardView: View {
    let prop: FormattedProperty?
    let label: String
    let writable: Bool

    private var valueColor: Color {
        if prop?.text == "on" { return Theme.ok }
        if prop?.text == "off" { return .secondary }
        return .primary
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                Spacer()
                if writable { Image(systemName: "slider.horizontal.3").font(.caption2).foregroundStyle(Theme.accent) }
            }
            Text(prop?.text ?? "—")
                .font(prop.map { $0.text.count > 14 ? .footnote : .callout } ?? .callout)
                .fontWeight(.medium).foregroundStyle(valueColor).lineLimit(2)
        }
        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        .padding(12)
        .glassCard(cornerRadius: 16)
        .overlay(writable ? RoundedRectangle(cornerRadius: 16).stroke(Theme.accent.opacity(0.4), lineWidth: 1) : nil)
    }
}
