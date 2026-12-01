import SwiftUI

enum ChartSmoothingLevel: String, CaseIterable, Identifiable, Sendable {
    case off, light, strong

    static let preferenceKey = "chartSmoothing"

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .off: "Off"
        case .light: "Light"
        case .strong: "Strong"
        }
    }

    var window: TimeInterval {
        switch self {
        case .off: 0
        case .light: 2
        case .strong: 6
        }
    }
}
