import Solta5Core
import SwiftUI

/// Trips tab: the ride in progress, lifetime totals and the scooter's ride log
/// (a copy is kept on the iPhone, so it can be read with the scooter off).
struct TripsView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        NavigationStack {
            ScrollView {
                GlassEffectContainer(spacing: 8) {
                    VStack(spacing: 14) {
                        RecordedRidesCard(
                            archive: model.rideArchive,
                            connected: model.phase == .ready,
                            start: model.startRideRecording,
                            stop: model.stopRideRecording
                        )
                        if model.activeProfile == nil && model.phase != .ready {
                            ContentUnavailableView {
                                Label("No scooter ride log", systemImage: "road.lanes")
                            } description: {
                                Text("Once your scooter is connected, its ride log shows up here — and stays readable when it's off.")
                            }
                            .padding(.vertical, 16)
                        } else {
                            if model.phase == .ready { CurrentRideCard() }
                            TotalsCard()
                            RideLogCard()
                        }
                    }
                    .frame(maxWidth: 680)
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                    .padding(.bottom, 24)
                    .frame(maxWidth: .infinity)
                }
            }
            .background(Theme.background)
            .navigationTitle("Trips")
        }
    }
}

private struct CurrentRideCard: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dynamicTypeSize) private var dynamicType

    var body: some View {
        let layout = dynamicType.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        return VStack(alignment: .leading, spacing: 10) {
            GroupTitle(title: "This ride", detail: model.isMoving ? "Riding" : nil)
            layout {
                MetricTile(title: "Distance", value: Fmt.num(model.num("1.9")), unit: model.distanceUnit)
                MetricTile(title: "Time", value: model.properties["2.8"]?.text ?? "—")
                MetricTile(title: "Top speed", value: Fmt.num(model.num("2.9")), unit: model.speedUnit)
            }
            .card()
        }
    }
}

private struct TotalsCard: View {
    @EnvironmentObject var model: AppModel

    private var odometer: Double? {
        if model.phase == .ready, let v = model.num("2.6") { return v }
        return model.activeProfile?.snapshot?.odometer
    }

    private var imperial: Bool {
        model.phase == .ready ? model.imperial : (model.activeProfile?.snapshot?.imperial ?? false)
    }

    var body: some View {
        let rides = model.rides
        let unit = imperial ? "mi" : "km"
        let speedUnit = imperial ? "mph" : "km/h"
        let distance = rides.reduce(0.0) { $0 + $1.distance }
        let minutes = rides.reduce(0.0) { $0 + $1.minutes }
        let top = rides.map { $0.topSpeed }.max()
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Odometer").font(.caption).foregroundStyle(Theme.dim)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(Fmt.num(odometer))
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text(unit).font(.title3).foregroundStyle(Theme.dim)
                }
            }
            if !rides.isEmpty {
                Divider().overlay(Theme.hairline)
                HStack(alignment: .top, spacing: 10) {
                    total("Logged rides", "\(rides.count)")
                    total("Distance", "\(Fmt.num(distance)) \(unit)")
                    total("Time", Fmt.minutes(minutes))
                }
                HStack(alignment: .top, spacing: 10) {
                    total("Average", minutes > 0 ? "\(Fmt.num(distance / (minutes / 60))) \(speedUnit)" : "—")
                    total("Best top speed", top.map { "\(Fmt.num($0)) \(speedUnit)" } ?? "—")
                    Spacer().frame(maxWidth: .infinity)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func total(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(L10n.text(title)).font(.caption).foregroundStyle(Theme.dim).lineLimit(1)
            Text(value).font(.subheadline.weight(.semibold)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct RideLogCard: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        let rides = model.rides
        VStack(alignment: .leading, spacing: 10) {
            GroupTitle(title: "Ride log", detail: rides.isEmpty ? nil : "Kept by the scooter")
            VStack(alignment: .leading, spacing: 0) {
                if rides.isEmpty {
                    Text(model.phase == .ready ? "No rides recorded yet." : "Connect once to load the ride log.")
                        .font(.footnote)
                        .foregroundStyle(Theme.dim)
                        .padding(.vertical, 6)
                }
                ForEach(Array(rides.enumerated()), id: \.offset) { index, ride in
                    RideRow(number: index + 1, ride: ride)
                    if index < rides.count - 1 {
                        Divider().overlay(Theme.hairline)
                    }
                }
            }
            .card(16)
        }
    }
}

private struct RideRow: View {
    let number: Int
    let ride: RideRecord

    var body: some View {
        let speedUnit = ride.imperial ? "mph" : "km/h"
        HStack(alignment: .center, spacing: 14) {
            Text("\(number)")
                .font(.footnote.weight(.bold))
                .frame(width: 30, height: 30)
                .background(Theme.faint, in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline) {
                    Text(ride.dist).font(.headline).monospacedDigit()
                    Spacer()
                    Text(Fmt.minutes(ride.minutes)).font(.subheadline).foregroundStyle(Theme.dim).monospacedDigit()
                }
                Text("Avg \(Fmt.num(ride.avgSpeed)) · top \(Fmt.num(ride.topSpeed)) \(speedUnit)")
                    .font(.caption)
                    .foregroundStyle(Theme.dim)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }
}
