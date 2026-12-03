import Combine
import SwiftUI

/// Updates only the view consuming the portion of telemetry selected by this projection.
struct TelemetryValue<Value: Equatable, Content: View>: View {
    private typealias ReadingPublisher = Published<LiveScooterTelemetry.Reading>.Publisher
    private let updates: Publishers.RemoveDuplicates<Publishers.Map<ReadingPublisher, Value>>
    private let content: (Value) -> Content
    @State private var value: Value

    init(
        live: LiveScooterTelemetry,
        select: @escaping (LiveScooterTelemetry.Reading) -> Value,
        @ViewBuilder content: @escaping (Value) -> Content
    ) {
        _value = State(initialValue: select(live.reading))
        updates = live.$reading.map(select).removeDuplicates()
        self.content = content
    }

    var body: some View {
        content(value)
            .onReceive(updates) { newValue in
                if value != newValue { value = newValue }
            }
    }
}

struct LiveSpeedValue: View {
    let live: LiveScooterTelemetry
    let unit: String
    var large = false

    var body: some View {
        TelemetryValue(live: live, select: { Sample(value: $0.speed, hasReceived: $0.speedHasSample) }) { sample in
            SpeedReading(
                value: sample.value, unit: unit, large: large,
                availability: ReadoutAvailability(value: sample.value, hasReceived: sample.hasReceived)
            )
        }
    }

    private struct Sample: Equatable {
        var value: Double?
        var hasReceived: Bool
    }
}

enum ReadoutAvailability {
    case waiting, delayed

    init?(value: Double?, hasReceived: Bool) {
        guard value == nil else { return nil }
        self = hasReceived ? .delayed : .waiting
    }
}

private struct ReadoutStatus: View {
    let availability: ReadoutAvailability

    var body: some View {
        switch availability {
        case .waiting:
            Label("Waiting for reading", systemImage: "ellipsis.circle")
                .font(.caption2)
                .foregroundStyle(Theme.dim)
        case .delayed:
            Label("Reading delayed", systemImage: "clock")
                .font(.caption2)
                .foregroundStyle(Theme.warn)
        }
    }
}

struct SpeedReading: View {
    @Environment(\.appAppearance) private var appearance
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 52
    let value: Double?
    let unit: String
    var large = false
    var availability: ReadoutAvailability?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label("Average speed", systemImage: "speedometer")
                .font(.footnote.weight(.medium))
                .foregroundStyle(Theme.dim)
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(appearance.speedPrecision.format(value, ride: large))
                    .font(.system(size: numberSize * (large ? 1.22 : 1), weight: .bold, design: .rounded))
                    .foregroundStyle(value == nil ? Theme.dim : appearance.accent.color)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                Text(unit)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.dim)
                    .fixedSize()
            }
            if let availability { ReadoutStatus(availability: availability) }
        }
        .accessibilityElement(children: .combine)
    }
}

struct LivePowerCard: View {
    let live: LiveScooterTelemetry
    let showsPower: Bool
    let showsElectrical: Bool
    let showsHeating: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if showsPower { LiveWattsValue(live: live) }
            if showsElectrical { LiveElectricalValues(live: live) }
            if showsHeating {
                if showsPower || showsElectrical { Divider() }
                LiveMotorHeating(live: live)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

struct LiveWattsValue: View {
    @Environment(\.appAppearance) private var appearance
    let live: LiveScooterTelemetry
    var compact = false

    var body: some View {
        TelemetryValue(live: live, select: {
            Sample(watts: $0.electricalWatts, directionKnown: $0.powerDirectionKnown, hasReceived: $0.powerHasSample)
        }) { sample in
            VStack(alignment: .leading, spacing: 2) {
                Label(sample.title, systemImage: sample.directedPower < 0 ? "bolt.batteryblock" : "bolt.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.dim)
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(Fmt.whole(sample.watts.map { abs($0) }))
                        .font(.system(compact ? .title : .largeTitle, design: .rounded).weight(.bold))
                        .foregroundStyle(sample.watts == nil ? Theme.dim : appearance.accent.color)
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                    Text("W")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.dim)
                }
                if let availability = ReadoutAvailability(value: sample.watts, hasReceived: sample.hasReceived) {
                    ReadoutStatus(availability: availability)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    private struct Sample: Equatable {
        var watts: Double?
        var directionKnown: Bool
        var hasReceived: Bool

        var directedPower: Double { directionKnown ? (watts ?? 0) : 0 }

        var title: LocalizedStringKey {
            if directedPower < 0 { return "Battery charging" }
            if directedPower > 0 { return "Battery draw" }
            return "Battery power"
        }
    }
}

private struct LiveElectricalValues: View {
    @Environment(\.dynamicTypeSize) private var dynamicType
    let live: LiveScooterTelemetry

    var body: some View {
        let layout = dynamicType.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        return TelemetryValue(live: live, select: { Sample(voltage: $0.voltage, current: $0.current) }) { sample in
            layout {
                MetricTile(title: "Voltage", value: Fmt.num(sample.voltage, decimals: 2), unit: "V")
                MetricTile(title: "Current", value: Fmt.num(sample.current, decimals: 2), unit: "A")
            }
        }
    }

    private struct Sample: Equatable {
        var voltage: Double?
        var current: Double?
    }
}

struct LiveMotorHeating: View {
    @Environment(\.dynamicTypeSize) private var dynamicType
    let live: LiveScooterTelemetry

    var body: some View {
        let layout = dynamicType.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        return VStack(alignment: .leading, spacing: 6) {
            Label("Estimated motor heating", systemImage: "thermometer.medium")
                .font(.footnote.weight(.medium))
                .foregroundStyle(Theme.dim)
            TelemetryValue(live: live, select: {
                Sample(loss: $0.estimatedHeatLossWatts, rise: $0.estimatedTemperatureRiseCelsius)
            }) { sample in
                layout {
                    MetricTile(title: "Heat loss", value: Fmt.whole(sample.loss), unit: "W")
                    MetricTile(title: "Temperature rise", value: temperatureRise(sample.rise), unit: "°C")
                }
            }
        }
    }

    private func temperatureRise(_ rise: Double?) -> String {
        guard let rise, rise.isFinite else { return "—" }
        return rise.formatted(.number.sign(strategy: .always(includingZero: false)).precision(.fractionLength(0...1)).locale(L10n.locale))
    }

    private struct Sample: Equatable {
        var loss: Double?
        var rise: Double?
    }
}
