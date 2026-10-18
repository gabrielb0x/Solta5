import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct LoginSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    enum Method: String, CaseIterable { case password = "Password", qr = "QR code" }
    @State private var method: Method = .password
    @State private var username = ""
    @State private var password = ""
    @State private var code = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                ScrollView {
                    VStack(spacing: 16) {
                        Picker("Method", selection: $method) {
                            ForEach(Method.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.segmented)

                        if method == .password { passwordSection } else { qrSection }

                        if let err = model.errorText {
                            Text(err).font(.footnote).foregroundStyle(Theme.bad)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(16)
                }
            }
            .navigationTitle("Sign in")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
        .onChange(of: model.cloudLoggedIn) { _, now in if now { dismiss() } }
        .task(id: method == .qr ? (model.qr?.longPollURL ?? "start") : "") {
            if method == .qr {
                if model.qr == nil { await model.startQR() }
                if model.qr != nil { await model.waitForQRScan() }
            }
        }
    }

    private var passwordSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if model.needs2FA {
                Text("Enter the code Xiaomi emailed you.").font(.footnote).foregroundStyle(.secondary)
                TextField("Email code", text: $code)
                    .textFieldStyle(.roundedBorder).keyboardType(.numberPad)
                Button { Task { await model.submit2FA(code: code) } } label: {
                    Label("Verify", systemImage: "checkmark.shield")
                        .frame(maxWidth: .infinity)
                }.glassButton(prominent: true).disabled(model.cloudBusy || code.isEmpty)
            } else {
                TextField("Email, phone or Xiaomi ID", text: $username)
                    .textFieldStyle(.roundedBorder).textInputAutocapitalization(.never).autocorrectionDisabled()
                SecureField("Password", text: $password)
                    .textFieldStyle(.roundedBorder)
                Button { Task { await model.loginPassword(username: username, password: password) } } label: {
                    Label("Sign in", systemImage: "arrow.right.circle")
                        .frame(maxWidth: .infinity)
                }.glassButton(prominent: true).disabled(model.cloudBusy || username.isEmpty || password.isEmpty)
            }
            if model.cloudBusy { ProgressView().frame(maxWidth: .infinity) }
        }
        .panel()
    }

    private var qrSection: some View {
        VStack(spacing: 14) {
            Text("Scan with the Mi Home / Xiaomi Home app on another device, then confirm the login there.")
                .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
            #if canImport(UIKit)
            if let data = model.qrImage, let ui = UIImage(data: data) {
                Image(uiImage: ui).resizable().interpolation(.none).scaledToFit()
                    .frame(width: 240, height: 240)
                    .padding(8).background(.white, in: RoundedRectangle(cornerRadius: 16))
            } else {
                ProgressView("Generating QR…").frame(height: 240)
            }
            #endif
            if model.qr != nil { Label("Waiting for scan…", systemImage: "hourglass").font(.footnote).foregroundStyle(.secondary) }
            Button { Task { await model.startQR() } } label: { Label("New QR", systemImage: "arrow.clockwise") }
                .glassButton()
        }
        .panel()
    }
}

struct ManualKeySheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var name = "My scooter"
    @State private var hex = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background
                VStack(spacing: 16) {
                    Text("Paste the 64-hex-character LTMK (32-byte login key). It stays on this device.")
                        .font(.footnote).foregroundStyle(.secondary)
                    TextField("Name", text: $name).textFieldStyle(.roundedBorder)
                    TextField("LTMK hex", text: $hex)
                        .textFieldStyle(.roundedBorder).textInputAutocapitalization(.never).autocorrectionDisabled()
                    Button {
                        model.setManualLtmk(hex: hex, name: name)
                        dismiss()
                    } label: { Label("Save key", systemImage: "key.fill").frame(maxWidth: .infinity) }
                        .glassButton(prominent: true)
                        .disabled(hex.replacingOccurrences(of: " ", with: "").count != 64)
                    Spacer()
                }
                .padding(16)
            }
            .navigationTitle("Enter key")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
    }
}
