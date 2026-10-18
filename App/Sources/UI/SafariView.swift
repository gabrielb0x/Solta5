import SafariServices
import SwiftUI

struct IdentifiedURL: Identifiable {
    let url: URL
    var id: String { url.absoluteString }
}

/// In-app Safari sheet. Used for Xiaomi's own pages (identity verification, web
/// sign-in for the QR flow) so the app stays in the foreground and keeps polling.
struct SafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        let vc = SFSafariViewController(url: url)
        vc.preferredControlTintColor = .white
        vc.preferredBarTintColor = .black
        vc.dismissButtonStyle = .close
        return vc
    }

    func updateUIViewController(_ vc: SFSafariViewController, context: Context) {}
}
