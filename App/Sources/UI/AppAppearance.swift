import CoreGraphics
import Foundation
import SwiftUI

struct AppAppearance: Codable, Equatable {
    enum Accent: Codable, Hashable {
        case preset(Preset)
        case custom(RGB)

        enum Preset: String, Codable, CaseIterable, Identifiable {
            case white, glacier, mint, amber, rose

            var id: Self { self }
            var title: String { L10n.text(rawValue.capitalized) }

            var rgb: RGB {
                switch self {
                case .white: RGB(red: 1, green: 1, blue: 1)
                case .glacier: RGB(red: 0.50, green: 0.80, blue: 1)
                case .mint: RGB(red: 0.47, green: 0.92, blue: 0.73)
                case .amber: RGB(red: 1, green: 0.78, blue: 0.43)
                case .rose: RGB(red: 1, green: 0.64, blue: 0.74)
                }
            }
        }

        struct RGB: Codable, Hashable {
            let red: Double
            let green: Double
            let blue: Double

            init(red: Double, green: Double, blue: Double) {
                self.red = max(0, min(1, red))
                self.green = max(0, min(1, green))
                self.blue = max(0, min(1, blue))
            }

            init?(_ color: CGColor) {
                guard let sRGB = CGColorSpace(name: CGColorSpace.sRGB),
                      let components = color.converted(to: sRGB, intent: .relativeColorimetric, options: nil)?.components,
                      components.count >= 3 else { return nil }
                self.init(red: Double(components[0]), green: Double(components[1]), blue: Double(components[2]))
            }

            var cgColor: CGColor {
                CGColor(red: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue), alpha: 1)
            }
            var color: Color { Color(.sRGB, red: red, green: green, blue: blue) }

            private var linearChannels: (red: Double, green: Double, blue: Double) {
                (Self.linear(red), Self.linear(green), Self.linear(blue))
            }

            private var luminance: Double {
                let (r, g, b) = linearChannels
                return 0.2126 * r + 0.7152 * g + 0.0722 * b
            }

            var readableColor: Color {
                // Lift dark color choices for foreground use on the app's dark glass.
                let minimumLuminance = 0.34
                let luminance = self.luminance
                guard luminance < minimumLuminance else { return color }
                let (r, g, b) = linearChannels
                let lift = (minimumLuminance - luminance) / (1 - luminance)
                return Color(.sRGBLinear, red: r + (1 - r) * lift, green: g + (1 - g) * lift, blue: b + (1 - b) * lift)
            }

            private static func linear(_ channel: Double) -> Double {
                if channel <= 0.04045 { return channel / 12.92 }
                return pow((channel + 0.055) / 1.055, 2.4)
            }
        }

        var rgb: RGB {
            switch self {
            case .preset(let preset): preset.rgb
            case .custom(let rgb): rgb
            }
        }

        var color: Color { rgb.readableColor }

        init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let preset = try? container.decode(Preset.self) {
                self = .preset(preset)
            } else {
                self = .custom(try container.decode(RGB.self))
            }
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.singleValueContainer()
            switch self {
            case .preset(let preset): try container.encode(preset)
            case .custom(let rgb): try container.encode(rgb)
            }
        }
    }

    enum Backdrop: String, Codable, CaseIterable, Identifiable {
        case midnight, black, graphite

        var id: Self { self }
        var title: String { L10n.text(rawValue.capitalized) }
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
        var title: String { L10n.text(rawValue.capitalized) }

        func effect(tint: Color) -> Glass {
            switch self {
            case .frosted: .regular
            case .clear: .clear
            case .tinted: .regular.tint(tint)
            }
        }
    }

    enum NavigationTab: String, CaseIterable, Identifiable {
        case home, scooter, trips, settings

        var id: Self { self }
        var title: String { L10n.text(rawValue.capitalized) }

        var icon: String {
            switch self {
            case .home: "gauge.with.dots.needle.67percent"
            case .scooter: "scooter"
            case .trips: "road.lanes"
            case .settings: "gearshape"
            }
        }

        var destination: AppTab {
            switch self {
            case .home: .home
            case .scooter: .scooter
            case .trips: .trips
            case .settings: .settings
            }
        }
    }

    enum BatteryGauge: String, Codable, CaseIterable, Identifiable {
        case ring, compact

        var id: Self { self }
        var title: String { L10n.text(rawValue.capitalized) }
    }

    enum SpeedPrecision: String, Codable, CaseIterable, Identifiable {
        case automatic, whole, decimal

        var id: Self { self }
        var title: String {
            switch self {
            case .automatic: L10n.text("Automatic")
            case .whole: L10n.text("Whole number")
            case .decimal: L10n.text("One decimal")
            }
        }

        func format(_ value: Double?, ride: Bool) -> String {
            guard let value, value.isFinite else { return "—" }
            return switch self {
            case .automatic: ride ? Fmt.whole(value) : Fmt.num(value)
            case .whole: Fmt.whole(value)
            case .decimal: value.formatted(.number.precision(.fractionLength(1)).locale(L10n.locale))
            }
        }
    }

    var accent: Accent = .preset(.white)
    var backdrop: Backdrop = .midnight
    var glass: GlassTreatment = .frosted
    private var glassTintStrength: Double?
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
    private var hideTabTitles: Bool?
    private var tabOrder: [String]?
    private var activityAppearance: ScooterActivityPreferences?

    static let glassTintRange = 0.0...0.45
    private static let defaultGlassTint = 0.26

    init() {}

    var liveActivityPreferences: ScooterActivityPreferences {
        get { activityAppearance ?? ScooterActivityPreferences() }
        set { activityAppearance = newValue == ScooterActivityPreferences() ? nil : newValue }
    }

    var showTabTitles: Bool {
        get { hideTabTitles != true }
        set { hideTabTitles = newValue ? nil : true }
    }

    var glassTintOpacity: Double {
        get { glassTintStrength ?? Self.defaultGlassTint }
        set {
            let strength = min(Self.glassTintRange.upperBound, max(Self.glassTintRange.lowerBound, newValue))
            glassTintStrength = strength == Self.defaultGlassTint ? nil : strength
        }
    }

    var glassEffect: Glass { glass.effect(tint: accent.rgb.color.opacity(glassTintOpacity)) }

    var selectedGlassEffect: Glass {
        let material: Glass = glass == .clear ? .clear : .regular
        let strength = glass == .tinted ? min(0.60, glassTintOpacity * 1.5) : 0.30
        return material.tint(accent.rgb.color.opacity(strength))
    }

    var navigationTabs: [NavigationTab] {
        // The merged tab takes the earlier position of Trips and Performance in old custom orders.
        let savedTabs = (tabOrder ?? []).compactMap { key in
            key == "performance" ? NavigationTab.trips : NavigationTab(rawValue: key)
        }
        var included = Set<NavigationTab>()
        return (savedTabs + NavigationTab.allCases).filter { included.insert($0).inserted }
    }

    mutating func moveTabs(from offsets: IndexSet, to destination: Int) {
        var reordered = navigationTabs
        reordered.move(fromOffsets: offsets, toOffset: destination)
        tabOrder = reordered == NavigationTab.allCases ? nil : reordered.map(\.rawValue)
    }

    mutating func resetTabOrder() {
        tabOrder = nil
    }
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
