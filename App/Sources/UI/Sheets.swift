import Solta5Core
import SwiftUI

struct PinEntrySheet: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    let verify: (String) -> Bool
    @State private var pin = ""
    @State private var wrong = false
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "lock.shield").font(.system(size: 40)).foregroundStyle(Theme.ink)
                SecureField("PIN", text: $pin)
                    .keyboardType(.numberPad).multilineTextAlignment(.center)
                    .focused($focused)
                    .monoField()
                if wrong { Text("Wrong PIN.").font(.footnote).foregroundStyle(Theme.bad) }
                Button {
                    if verify(pin) { dismiss() } else { wrong = true; pin = "" }
                } label: { Label("Unlock", systemImage: "lock.open").frame(maxWidth: .infinity) }
                    .glassButton(prominent: true).disabled(pin.isEmpty)
                Spacer()
            }
            .padding(20)
            .background(Theme.background)
            .navigationTitle(L10n.text(title)).navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .onAppear { focused = true }
        }
        .presentationDetents([.medium])
        .presentationBackground(.black)
    }
}

/// Choose the Solta5 unlock PIN: type it, then type it again.
struct SetPinSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var first = ""
    @State private var second = ""
    @State private var confirming = false
    @State private var mismatch = false
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "lock.shield").font(.system(size: 40)).foregroundStyle(Theme.ink)
                Text(confirming ? "Type the same PIN again."
                                : "Choose a PIN of 4 digits or more. Solta5 asks for it before unlocking the scooter.")
                    .font(.footnote).foregroundStyle(Theme.dim).multilineTextAlignment(.center)
                SecureField("PIN", text: confirming ? $second : $first)
                    .keyboardType(.numberPad).multilineTextAlignment(.center)
                    .focused($focused)
                    .monoField()
                    .id(confirming)
                if mismatch {
                    Text("The two PINs didn't match — try again.").font(.footnote).foregroundStyle(Theme.bad)
                }
                Button { next() } label: {
                    Text(confirming ? "Save PIN" : "Next").frame(maxWidth: .infinity)
                }
                .glassButton(prominent: true)
                .disabled((confirming ? second : first).count < 4)
                Spacer()
            }
            .padding(20)
            .background(Theme.background)
            .navigationTitle(model.hasPin ? "Change PIN" : "Set PIN").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .onAppear { focused = true }
        }
        .presentationDetents([.medium])
        .presentationBackground(.black)
    }

    private func next() {
        if !confirming {
            confirming = true
            mismatch = false
            focused = true
            return
        }
        if first == second {
            model.setPin(first)
            dismiss()
        } else {
            mismatch = true
            confirming = false
            first = ""
            second = ""
            focused = true
        }
    }
}

/// Prompts for the Mi Home sharing PIN when a cloud key is PIN-protected,
/// then retries fetching the key with it.
struct SharingPinSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    let device: XiaomiCloud.CloudDevice
    @State private var pin = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "lock.shield").font(.system(size: 40)).foregroundStyle(Theme.ink)
                Text("“\(device.name)” is shared with a PIN. Enter the Mi Home sharing PIN to fetch its key.")
                    .font(.footnote).foregroundStyle(Theme.dim).multilineTextAlignment(.center)
                SecureField("Sharing PIN", text: $pin)
                    .keyboardType(.numberPad).multilineTextAlignment(.center)
                    .focused($focused)
                    .monoField()
                if let err = model.errorText {
                    Text(err).font(.footnote).foregroundStyle(Theme.bad).multilineTextAlignment(.center)
                }
                Button {
                    Task {
                        await model.selectCloudDevice(device, pincode: pin)
                        if model.pinRequiredDevice == nil { dismiss() } else { pin = "" }
                    }
                } label: {
                    HStack {
                        if model.cloudBusy { ProgressView().tint(.black) }
                        Label("Unlock key", systemImage: "key.fill")
                    }.frame(maxWidth: .infinity)
                }
                .glassButton(prominent: true).disabled(pin.isEmpty || model.cloudBusy)
                Spacer()
            }
            .padding(20)
            .background(Theme.background)
            .navigationTitle("Sharing PIN").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .onAppear { focused = true }
        }
        .presentationDetents([.medium])
        .presentationBackground(.black)
    }
}

/// Lock asks for confirmation; unlock asks for the Solta5 PIN when one is set.
struct LockGuard: ViewModifier {
    @ObservedObject var model: AppModel
    @Binding var confirmLock: Bool?
    @Binding var askPin: Bool

    /// Start the lock / unlock flow for the scooter's current state.
    @MainActor
    static func request(model: AppModel, confirmLock: Binding<Bool?>, askPin: Binding<Bool>) {
        let locked = model.isLocked ?? false
        if locked && model.hasPin {
            askPin.wrappedValue = true
        } else {
            confirmLock.wrappedValue = !locked
        }
    }

    func body(content: Content) -> some View {
        content
            .confirmationDialog(confirmLock == true ? "Lock the scooter?" : "Unlock the scooter?",
                                isPresented: Binding(get: { confirmLock != nil }, set: { if !$0 { confirmLock = nil } }),
                                titleVisibility: .visible) {
                if let lock = confirmLock {
                    Button(lock ? "Lock" : "Unlock") { model.setLocked(lock); confirmLock = nil }
                }
                Button("Cancel", role: .cancel) { confirmLock = nil }
            }
            .sheet(isPresented: $askPin) {
                PinEntrySheet(title: "Unlock scooter") { pin in
                    if model.verifyPin(pin) { model.setLocked(false); return true }
                    return false
                }
            }
    }
}
