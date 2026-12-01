import Solta5Core
import SwiftUI

struct LoginSheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    enum Method: String, CaseIterable { case password = "Password", qr = "QR code" }
    @State private var method: Method = .password
    @State private var username = ""
    @State private var password = ""
    @State private var captcha = ""
    @State private var code = ""
    @State private var sendCaptcha = ""
    @State private var safari: IdentifiedURL?
    @State private var showLog = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if model.verification == nil {
                        Picker("Method", selection: $method) {
                            ForEach(Method.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }

                    if method == .password {
                        if let v = model.verification { verificationPanel(v) } else { credentialsPanel }
                    } else {
                        qrPanel
                    }

                    if let err = model.errorText {
                        Label(err, systemImage: "exclamationmark.triangle.fill")
                            .font(.footnote).foregroundStyle(Theme.bad)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .panel(14)
                    }

                    if !model.loginLog.isEmpty { logPanel }
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.background)
            .navigationTitle("Xiaomi account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
        .presentationBackground(.black)
        .sheet(item: $safari) { item in SafariView(url: item.url).ignoresSafeArea() }
        .onChange(of: model.cloudLoggedIn) { _, now in if now { dismiss() } }
        .task(id: method == .qr ? (model.qr?.longPollURL ?? "start") : "") {
            guard method == .qr else { return }
            if model.qr == nil { await model.startQR() }
            if model.qr != nil { await model.waitForQRScan() }
        }
    }

    // MARK: - Password

    private var credentialsPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Email, phone or Xiaomi ID", text: $username)
                .textContentType(.username).keyboardType(.emailAddress)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                .monoField()
            SecureField("Password", text: $password)
                .textContentType(.password)
                .monoField()

            if let cap = model.loginCaptcha {
                Text(cap.wrongAnswer ? "Those characters didn't match — here's a new image."
                                     : "Xiaomi wants to make sure you're not a robot. Type the characters below.")
                    .font(.footnote).foregroundStyle(cap.wrongAnswer ? Theme.warn : Theme.dim)
                WhiteImageCard(data: cap.image)
                TextField("Characters (case-sensitive)", text: $captcha)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .monoField()
            }

            Button {
                let answer = model.loginCaptcha == nil ? nil : captcha
                captcha = ""
                Task { await model.loginPassword(username: username, password: password, captcha: answer) }
            } label: {
                HStack {
                    if model.cloudBusy { ProgressView().tint(.black) }
                    Text(model.cloudBusy ? "Signing in…" : "Sign in")
                }
                .frame(maxWidth: .infinity)
            }
            .glassButton(prominent: true)
            .disabled(model.cloudBusy || username.isEmpty || password.isEmpty || (model.loginCaptcha != nil && captcha.isEmpty))

            Text("Your password goes only to Xiaomi (hashed). Solta5 keeps the resulting session on this iPhone to fetch your scooter's key.")
                .font(.caption2).foregroundStyle(Theme.dim)
        }
        .panel()
    }

    // MARK: - Identity check (2FA)

    private func verificationPanel(_ v: VerificationState) -> some View {
        let other = v.challenge.methods.first(where: { $0 != v.method })
        return VStack(alignment: .leading, spacing: 14) {
            SectionHeader(icon: "lock.shield", title: "Verify it's you")

            statusLine(v)

            TextField("Verification code", text: $code)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .font(.system(.title3, design: .rounded).monospacedDigit())
                .monoField()

            Button {
                Task { await model.verifyCode(code) }
            } label: {
                HStack {
                    if model.cloudBusy { ProgressView().tint(.black) }
                    Text(model.cloudBusy ? "Checking…" : "Verify")
                }
                .frame(maxWidth: .infinity)
            }
            .glassButton(prominent: true)
            .disabled(model.cloudBusy || code.trimmingCharacters(in: .whitespaces).count < 4)

            HStack(spacing: 10) {
                Button {
                    Task { await model.sendVerificationCode(method: v.method) }
                } label: { Label("Resend", systemImage: "arrow.clockwise").frame(maxWidth: .infinity) }
                    .glassButton()
                if let other = other {
                    Button {
                        Task { await model.sendVerificationCode(method: other) }
                    } label: {
                        Label(other == .phone ? "Use SMS" : "Use email",
                              systemImage: other == .phone ? "message" : "envelope")
                            .frame(maxWidth: .infinity)
                    }
                    .glassButton()
                }
            }
            .disabled(v.status == .sending)

            Divider().overlay(Theme.hairline)

            VStack(alignment: .leading, spacing: 8) {
                Text("Still nothing? Open Xiaomi's own verification page, send the code from there, then type it here.")
                    .font(.footnote).foregroundStyle(Theme.dim)
                Button { safari = IdentifiedURL(url: v.challenge.verifyPageURL) } label: {
                    Label("Open Xiaomi verification page", systemImage: "safari").frame(maxWidth: .infinity)
                }
                .glassButton()
            }

            Button(role: .destructive) {
                code = ""
                model.cancelLogin()
            } label: { Text("Start over").font(.footnote) }
                .buttonStyle(.plain).foregroundStyle(Theme.dim)
                .frame(maxWidth: .infinity)
        }
        .panel()
    }

    @ViewBuilder
    private func statusLine(_ v: VerificationState) -> some View {
        let via = v.method == .phone ? "SMS" : L10n.text("email")
        let dest = v.challenge.destinations[v.method].map { L10n.format(" to %@", $0) } ?? ""
        switch v.status {
        case .sending:
            HStack(spacing: 10) {
                ProgressView()
                Text("Asking Xiaomi to send a code by \(via)…").font(.footnote).foregroundStyle(Theme.dim)
            }
        case .sent:
            let spamHint = v.method == .email ? L10n.text(" — check your spam folder too") : ""
            Label("Xiaomi sent a code by \(via)\(dest). It can take a minute to arrive\(spamHint).",
                  systemImage: v.method == .phone ? "message.fill" : "envelope.fill")
                .font(.footnote)
        case .captcha(let image):
            VStack(alignment: .leading, spacing: 10) {
                Text("Xiaomi wants a captcha before sending the code by \(via).").font(.footnote).foregroundStyle(Theme.dim)
                WhiteImageCard(data: image)
                HStack(spacing: 10) {
                    TextField("Characters", text: $sendCaptcha)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .monoField()
                    Button("Send") {
                        let answer = sendCaptcha
                        sendCaptcha = ""
                        Task { await model.sendVerificationCode(method: v.method, captcha: answer) }
                    }
                    .glassButton(prominent: true)
                    .disabled(sendCaptcha.isEmpty)
                }
            }
        case .failed(let message):
            Label("Xiaomi did not send the code by \(via): \(message)", systemImage: "exclamationmark.triangle.fill")
                .font(.footnote).foregroundStyle(Theme.warn)
        }
    }

    // MARK: - QR

    private var qrPanel: some View {
        VStack(spacing: 14) {
            Text("Scan with the Xiaomi Home app on another phone, then confirm there.")
                .font(.footnote).foregroundStyle(Theme.dim).multilineTextAlignment(.center)
            if let data = model.qrImage {
                WhiteImageCard(data: data, height: 220)
            } else {
                ProgressView("Generating QR…").frame(height: 236)
            }
            if model.qr != nil {
                Label("Waiting for confirmation…", systemImage: "hourglass").font(.footnote).foregroundStyle(Theme.dim)
            }
            if let q = model.qr, let url = URL(string: q.loginURL) {
                Button { safari = IdentifiedURL(url: url) } label: {
                    Label("Only this iPhone? Sign in on Xiaomi's site", systemImage: "safari").frame(maxWidth: .infinity)
                }
                .glassButton()
            }
            Button {
                model.qr = nil
                model.qrImage = nil
            } label: { Label("New QR code", systemImage: "arrow.clockwise") }
                .glassButton()
        }
        .frame(maxWidth: .infinity)
        .panel()
    }

    // MARK: - Log

    private var logPanel: some View {
        DisclosureGroup(isExpanded: $showLog) {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(model.loginLog.enumerated()), id: \.offset) { _, line in
                    Text(line).font(.system(.caption2, design: .monospaced)).foregroundStyle(Theme.dim)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Text("No passwords, codes or tokens are recorded here.").font(.caption2).foregroundStyle(Theme.dim)
                    .padding(.top, 4)
            }
            .textSelection(.enabled)
            .padding(.top, 8)
        } label: {
            Label("Sign-in log", systemImage: "list.bullet.rectangle").font(.footnote)
        }
        .tint(Theme.ink)
        .panel(14)
    }
}

struct ManualKeySheet: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @State private var name = "My scooter"
    @State private var hex = ""

    private var cleanHex: String { hex.filter { $0.isHexDigit } }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text("Paste the 64-hex-character LTMK (32-byte login key). It stays on this iPhone.")
                    .font(.footnote).foregroundStyle(Theme.dim)
                TextField("Name", text: $name).monoField()
                TextField("LTMK hex", text: $hex, axis: .vertical)
                    .font(.system(.footnote, design: .monospaced))
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .monoField()
                Text("\(cleanHex.count)/64").font(.caption2).foregroundStyle(cleanHex.count == 64 ? Theme.ink : Theme.dim)
                Button {
                    model.setManualLtmk(hex: cleanHex, name: name)
                    dismiss()
                } label: { Label("Save key", systemImage: "key.fill").frame(maxWidth: .infinity) }
                    .glassButton(prominent: true)
                    .disabled(cleanHex.count != 64)
                Spacer()
            }
            .padding(16)
            .background(Theme.background)
            .navigationTitle("Enter key")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
        }
        .presentationBackground(.black)
    }
}
