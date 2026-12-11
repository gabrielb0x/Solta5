import Foundation
import Solta5Core
import SwiftUI

struct TirePressureSection: View {
    @EnvironmentObject private var model: AppModel
    let profile: ScooterProfile
    let live: Bool
    @State private var editing = false

    var body: some View {
        Section {
            if let reading = profile.tirePressures {
                LabeledContent("Front tire", value: pressureText(reading.frontBar))
                LabeledContent("Rear tire", value: pressureText(reading.rearBar))
                LabeledContent("Measured on", value: reading.measuredAt.formatted(
                    .dateTime.day().month().year().hour().minute().locale(L10n.locale)
                ))
            }
            Button {
                editing = true
            } label: {
                Label("Record tire pressures", systemImage: "tirepressure")
            }
        } header: {
            Text("Tire pressure")
        } footer: {
            Text("Record readings from a pressure gauge. The scooter sends a calendar reminder for tire checks.")
        }
        .sheet(isPresented: $editing) {
            TirePressureEditor(reading: profile.tirePressures) { frontBar, rearBar in
                model.updateTirePressures(frontBar: frontBar, rearBar: rearBar, for: profile)
            }
        }

        Section("Tyre reminder") {
            if live {
                if let reminder = model.tireMaintenance {
                    reminderControls(reminder)
                        .disabled(model.tireReminderBusy)
                } else if !model.tireReminderBusy, model.tireReminderError == nil {
                    let status = model.tireReminderUnavailable ? "Tire reminder unavailable" : "Waiting for the tire reminder"
                    Text(L10n.text(status))
                        .foregroundStyle(Theme.dim)
                }
                if model.tireReminderBusy {
                    ProgressView("Waiting for confirmation…")
                }
                if let error = model.tireReminderError {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(Theme.warn)
                }
            } else {
                Text("Connect to manage the scooter’s tire reminder.")
                    .foregroundStyle(Theme.dim)
            }
        }
    }

    @ViewBuilder
    private func reminderControls(_ reminder: TireMaintenance) -> some View {
        let currentInterval = reminder.intervalDays == 0 ? 30 : reminder.intervalDays
        let intervals = Set([14, 30, 60, 90, 180, currentInterval]).sorted()
        Toggle("Remind me to check the tires", isOn: Binding(
            get: { reminder.reminderOn },
            set: { model.setTireReminder(enabled: $0, intervalDays: currentInterval) }
        ))
        Picker("Check interval", selection: Binding(
            get: { currentInterval },
            set: { model.setTireReminder(enabled: reminder.reminderOn, intervalDays: $0) }
        )) {
            ForEach(intervals, id: \.self) { days in
                Text(daysText(days)).tag(days)
            }
        }
        if reminder.state == .due {
            Label("Pressure check due", systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(Theme.warn)
        } else if let remainingDays = reminder.remainingDays {
            LabeledContent("Next check in", value: daysText(remainingDays))
        }
        if reminder.reminderOn {
            Button("Mark tires as checked") { model.markTiresChecked() }
        }
    }

    private func pressureText(_ bar: Double?) -> String {
        bar.map { "\(Fmt.num($0, decimals: 3)) bar" } ?? "—"
    }

    private func daysText(_ days: Int) -> String {
        L10n.format(days == 1 ? "%lld day" : "%lld days", Int64(days))
    }
}

private struct TirePressureEditor: View {
    private enum Field { case front, rear }

    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: Field?
    @State private var front: String
    @State private var rear: String
    let reading: TirePressureReading?
    let onSave: (Double?, Double?) -> Void

    init(reading: TirePressureReading?, onSave: @escaping (Double?, Double?) -> Void) {
        self.reading = reading
        _front = State(initialValue: Self.editorText(reading?.frontBar))
        _rear = State(initialValue: Self.editorText(reading?.rearBar))
        self.onSave = onSave
    }

    var body: some View {
        let frontBar = parse(front)
        let rearBar = parse(rear)
        let valid = (isBlank(front) || frontBar != nil) && (isBlank(rear) || rearBar != nil)
        let canSave = valid && (frontBar != nil || rearBar != nil || reading != nil)
        NavigationStack {
            Form {
                Section {
                    pressureField("Front tire", value: $front, field: .front)
                    pressureField("Rear tire", value: $rear, field: .rear)
                } footer: {
                    Text("Enter the pressures from the same check. Leave a field blank to clear that wheel’s reading.")
                }
                if !valid {
                    Text("Enter a valid pressure in bar.")
                        .font(.footnote)
                        .foregroundStyle(Theme.warn)
                }
            }
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.background)
            .navigationTitle("Record tire pressures")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(frontBar, rearBar)
                        dismiss()
                    }
                    .disabled(!canSave)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focusedField = nil }
                }
            }
        }
    }

    private func pressureField(_ title: LocalizedStringKey, value: Binding<String>, field: Field) -> some View {
        LabeledContent {
            HStack(spacing: 5) {
                TextField(text: value, prompt: Text("—")) { Text(title) }
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .focused($focusedField, equals: field)
                    .accessibilityLabel(title)
                Text("bar").foregroundStyle(Theme.dim)
            }
        } label: {
            Text(title)
        }
    }

    private func isBlank(_ text: String) -> Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private static func editorText(_ value: Double?) -> String {
        value?.formatted(.number.grouping(.never).precision(.fractionLength(0...15)).locale(L10n.locale)) ?? ""
    }

    private func parse(_ text: String) -> Double? {
        let separator = L10n.locale.decimalSeparator ?? "."
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ".", with: separator)
            .replacingOccurrences(of: ",", with: separator)
        let parts = input.components(separatedBy: separator)
        guard parts.count <= 2, parts.contains(where: { !$0.isEmpty }),
              parts.allSatisfy({ $0.utf8.allSatisfy { (48...57).contains($0) } }),
              let decimal = Decimal(string: input, locale: L10n.locale) else { return nil }
        let value = NSDecimalNumber(decimal: decimal).doubleValue
        return value.isFinite && value >= 0 ? value : nil
    }
}
