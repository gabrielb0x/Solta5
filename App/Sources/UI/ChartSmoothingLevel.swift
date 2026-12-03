import SwiftUI

enum ChartSmoothingLevel: String, CaseIterable, Identifiable, Sendable {
    case off, light, strong, veryStrong, ultraStrong

    static let preferenceKey = "chartSmoothing"

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .off: "Off"
        case .light: "Light"
        case .strong: "Strong"
        case .veryStrong: "Very strong"
        case .ultraStrong: "Ultra strong"
        }
    }

    var window: TimeInterval {
        switch self {
        case .off: 0
        case .light: 2
        case .strong: 6
        case .veryStrong: 12
        case .ultraStrong: 24
        }
    }
}
