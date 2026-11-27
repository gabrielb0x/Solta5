import SwiftUI

struct AppAppearance: Codable, Equatable {
    enum Accent: String, Codable, CaseIterable, Identifiable {
        case white, glacier, mint, amber, rose

        var id: Self { self }
        var title: String { rawValue.capitalized }

        var color: Color {
            switch self {
            case .white: .white
            case .glacier: Color(red: 0.50, green: 0.80, blue: 1)
            case .mint: Color(red: 0.47, green: 0.92, blue: 0.73)
            case .amber: Color(red: 1, green: 0.78, blue: 0.43)
            case .rose: Color(red: 1, green: 0.64, blue: 0.74)
            }
        }
    }

    enum Backdrop: String, Codable, CaseIterable, Identifiable {
        case midnight, black, graphite

        var id: Self { self }
        var title: String { rawValue.capitalized }
        var highlight: Color? {
            switch self {
            case .midnight: Color(red: 0.12, green: 0.17, blue: 0.22)
            case .black: nil
            case .graphite: Color(white: 0.20)
            }
        }
    }

    enum GlassTreatment: String, Codable, CaseIterable, Identifiable {
        case frosted, clear, tinted

        var id: Self { self }
        var title: String { rawValue.capitalized }

        func effect(accent: Accent) -> Glass {
            switch self {
            case .frosted: .regular
            case .clear: .clear
            case .tinted: .regular.tint(accent.color.opacity(0.26))
            }
        }
    }

    enum BatteryGauge: String, Codable, CaseIterable, Identifiable {
        case ring, compact

        var id: Self { self }
        var title: String { rawValue.capitalized }
    }

    enum SpeedPrecision: String, Codable, CaseIterable, Identifiable {
        case automatic, whole, decimal

        var id: Self { self }
        var title: String {
            switch self {
            case .automatic: "Automatic"
            case .whole: "Whole number"
            case .decimal: "One decimal"
            }
        }

        func format(_ value: Double?, ride: Bool) -> String {
            guard let value, value.isFinite else { return "—" }
            return switch self {
            case .automatic: ride ? Fmt.whole(value) : Fmt.num(value)
            case .whole: Fmt.whole(value)
            case .decimal: value.formatted(.number.precision(.fractionLength(1)))
            }
        }
    }

    var accent: Accent = .white
    var backdrop: Backdrop = .midnight
    var glass: GlassTreatment = .frosted
    var batteryGauge: BatteryGauge = .ring
    var speedPrecision: SpeedPrecision = .automatic
    var dashboardPower = true
    var dashboardElectrical = true
    var dashboardHeating = true
    var dashboardTrip = true
    var ridePower = true
    var rideHeating = true
    var rideTrip = true
    var tabScooterStatus = true
    var minimizeTabBar = true
}

@MainActor
final class AppearanceStore: ObservableObject {
    private static let key = "app.solta5.appearance"
    private let defaults: UserDefaults

    @Published var options: AppAppearance {
        didSet {
            if options != oldValue, let data = try? JSONEncoder().encode(options) {
                defaults.set(data, forKey: Self.key)
            }
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let data = defaults.data(forKey: Self.key)
        options = data.flatMap { try? JSONDecoder().decode(AppAppearance.self, from: $0) } ?? AppAppearance()
    }
}

private struct AppAppearanceKey: EnvironmentKey {
    static let defaultValue = AppAppearance()
}

extension EnvironmentValues {
    var appAppearance: AppAppearance {
        get { self[AppAppearanceKey.self] }
        set { self[AppAppearanceKey.self] = newValue }
    }
}
