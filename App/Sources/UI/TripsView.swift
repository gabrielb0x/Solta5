import Solta5Core
import SwiftUI

enum TripsDestination: Hashable {
    case library(RideLibrary)
    case scooterHistory
    case recordedRide(UUID, RideLibrary)
}

struct TripsView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.appAppearance) private var appearance
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicType
    @Namespace private var sectionSelection
    @State private var path: [TripsDestination] = []
    @State private var performanceMetric: TrendMetric = .power
    @State private var performanceWindow: TrendWindow = .all
    @State private var scrollPosition = ScrollPosition(edge: .top)

    var body: some View {
        NavigationStack(path: $path) {
            VStack(spacing: 0) {
                header
                scrollContent
            }
            .background(Theme.background)
            .navigationTitle("Trips")
            .toolbarVisibility(.hidden, for: .navigationBar)
            .navigationDestination(for: TripsDestination.self) { destination in
                Group {
                    switch destination {
                    case .library(let library):
                        RideArchiveLibraryView(archive: model.rideArchive, library: library)
                    case .scooterHistory:
                        ScooterHistoryView()
                    case .recordedRide(let id, let library):
                        RecordedRideDetailView(archive: model.rideArchive, id: id, library: library)
                    }
                }
                .toolbarVisibility(.visible, for: .navigationBar)
            }
        }
        .onChange(of: model.tripsSection) { _, _ in
            scrollPosition.scrollTo(edge: .top)
        }
        .onChange(of: model.tripsNavigationReset) { _, _ in
            path.removeAll()
            scrollPosition.scrollTo(edge: .top)
        }
    }

    private var header: some View {
        let layout = dynamicType.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 4))
            : AnyLayout(HStackLayout(spacing: 4))
        return VStack(alignment: .leading, spacing: 12) {
            Text("Trips")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            layout {
                sectionButton("Trips", section: .trips)
                sectionButton("Performance", section: .performance)
            }
            .padding(4)
            .appGlass(in: RoundedRectangle(cornerRadius: 22))
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Trip section")
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: model.tripsSection)
        }
        .frame(maxWidth: 680, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity)
    }

    private func sectionButton(_ title: LocalizedStringKey, section: TripsSection) -> some View {
        let selected = model.tripsSection == section
        let shape = RoundedRectangle(cornerRadius: 18)
        return Button {
            model.tripsSection = section
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(selected ? appearance.accent.inkOnColor : Theme.ink)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background {
                    if selected {
                        shape.fill(appearance.accent.fillColor)
                            .overlay(shape.strokeBorder(appearance.accent.color.opacity(0.45)))
                            .matchedGeometryEffect(id: "selection", in: sectionSelection)
                    }
                }
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var scrollContent: some View {
        ScrollView {
            ZStack(alignment: .top) {
                switch model.tripsSection {
                case .trips: tripActions.transition(.opacity)
                case .performance:
                    PerformanceView(metric: $performanceMetric, window: $performanceWindow)
                        .transition(.opacity)
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: model.tripsSection)
            .frame(maxWidth: 680)
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity)
        }
        .scrollPosition($scrollPosition)
    }

    private var tripActions: some View {
        GlassEffectContainer(spacing: 12) {
            VStack(spacing: 14) {
                RideCaptureCard(
                    archive: model.rideArchive,
                    automatic: model.autoRideCapture,
                    connected: model.phase == .ready,
                    start: model.startRideRecording,
                    finish: {
                        model.finishAutomaticRide()
                        path.append(.library(.recent))
                    }
                )
                RideLibraryLinks(archive: model.rideArchive)
                NavigationLink(value: TripsDestination.scooterHistory) {
                    TripsMenuLabel("Scooter history", subtitle: "Odometer and trips logged by the scooter.", icon: "road.lanes")
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct TripsMenuLabel: View {
    @Environment(\.appAppearance) private var appearance
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let icon: String
    let count: Int?

    init(_ title: LocalizedStringKey, subtitle: LocalizedStringKey, icon: String, count: Int? = nil) {
        self.title = title
        self.subtitle = subtitle
        self.icon = icon
        self.count = count
    }

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3.weight(.semibold))
                .foregroundStyle(appearance.accent.color)
                .frame(width: 30)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(subtitle).font(.footnote).foregroundStyle(Theme.dim)
            }
            Spacer(minLength: 4)
            if let count, count > 0 {
                Text(count, format: .number)
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Theme.dim)
            }
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.dim)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .glassControl()
    }
}

private struct ScooterHistoryView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if model.activeProfile == nil && model.phase != .ready {
                    ContentUnavailableView {
                        Label("No scooter ride log", systemImage: "road.lanes")
                    } description: {
                        Text("Once your scooter is connected, its ride log shows up here — and stays readable when it's off.")
                    }
                } else {
                    if model.phase == .ready { CurrentRideCard() }
                    TotalsCard()
                    RideLogCard()
                }
            }
            .frame(maxWidth: 680)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.background)
        .navigationTitle("Scooter history")
        .navigationBarTitleDisplayMode(.inline)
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
