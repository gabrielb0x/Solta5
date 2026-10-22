import Solta5Core
import SwiftUI

/// Opt-in developer tools: a read-only raw-property explorer and the one genuinely
/// hidden write the official app never sends (riding mode X / performance). Everything
/// here is unofficial; a write the scooter doesn't recognise is simply refused.
struct DeveloperView: View {
    @EnvironmentObject var model: AppModel
    @State private var siid = 2
    @State private var piid = 3

    private var live: Bool { model.phase == .ready }

    var body: some View {
        Form {
            introSection
            performanceSection
            explorerSection
            if !model.probeLog.isEmpty { resultsSection }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .tint(Theme.ink)
        .navigationTitle("Developer")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var introSection: some View {
        Section {
            Label("These tools talk to your scooter directly and are unofficial. Reads are safe; the one write below is experimental and may be refused.",
                  systemImage: "exclamationmark.triangle")
                .font(.footnote)
                .foregroundStyle(Theme.warn)
            if !live {
                Text("Connect to the scooter to use these tools.")
                    .font(.footnote).foregroundStyle(Theme.dim)
            }
        }
    }

    // MARK: - Experimental performance mode

    private var performanceSection: some View {
        Section {
            let current = model.intValue(AppModel.modeKey)
            let modeText = current.flatMap { raw in RidingMode.letter(raw: raw).map { "\($0) (raw \(raw))" } } ?? "—"
            LabeledContent("Current mode") {
                Text(modeText).foregroundStyle(Theme.dim)
            }
            Button {
                model.tryPerformanceMode()
            } label: {
                HStack {
                    RowLabel(title: "Try mode X / Performance",
                             subtitle: "Sends riding mode 4. Stop the scooter first.",
                             icon: "bolt.trianglebadge.exclamationmark",
                             busy: model.busyKeys.contains(AppModel.modeKey))
                    Spacer()
                    Image(systemName: "paperplane.fill").foregroundStyle(Theme.dim)
                }
            }
            .foregroundStyle(Theme.ink)
            .disabled(!live || model.isMoving)
            if let msg = model.controlMessage {
                Label(msg, systemImage: "info.circle").font(.footnote).foregroundStyle(Theme.dim)
            }
        } header: {
            Text("Experimental write")
        } footer: {
            Text("Mode 4 (X) is defined in the firmware but Xiaomi never released it, and it isn't confirmed on this scooter — it may be rejected (harmless). The built-in ~25 km/h ceiling can't be raised without a firmware/NVM write, which Solta5 never does.")
        }
    }

    // MARK: - Raw property explorer (read-only)

    private var explorerSection: some View {
        Section {
            Picker("Service (siid)", selection: $siid) {
                ForEach(1...6, id: \.self) { Text("\($0)").tag($0) }
            }
            Stepper(value: $piid, in: 1...40) {
                LabeledContent("Property (piid)", value: "\(piid)")
            }
            LabeledContent("Key", value: "\(siid).\(piid)")
            Button {
                model.probe(siid: siid, piid: piid)
            } label: {
                Label("Read \(siid).\(piid)", systemImage: "arrow.down.circle")
                    .frame(maxWidth: .infinity)
            }
            .glassButton(prominent: true)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
            .disabled(!live)
        } header: {
            Text("Raw property explorer")
        } footer: {
            Text("Reads any siid.piid over the live session. Read-only — secrets stay hidden. A few services (e.g. 5.x) return an error on this firmware.")
        }
    }

    private var resultsSection: some View {
        Section("Results") {
            ForEach(model.probeLog) { r in
                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text("\(r.key) · \(r.label)").font(.subheadline.weight(.semibold))
                        Spacer()
                        Text(r.time).font(.caption2.monospaced()).foregroundStyle(Theme.dim)
                    }
                    Text(r.text).font(.footnote).foregroundStyle(r.status == 0 ? Theme.ink : Theme.warn)
                    HStack(spacing: 10) {
                        Text(r.type).font(.caption2).foregroundStyle(Theme.dim)
                        if !r.rawHex.isEmpty {
                            Text("raw \(r.rawHex)").font(.caption2.monospaced()).foregroundStyle(Theme.dim)
                                .lineLimit(1).truncationMode(.middle)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }
}
