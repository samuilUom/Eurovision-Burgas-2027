import SwiftUI
import MapKit


@MainActor
final class WalkingRoute: ObservableObject {
    // Compatibility for existing one-leg UI. Waypoint UI must render every leg.
    @Published var route: MKRoute?
    @Published private(set) var legs: [MKRoute] = []
    @Published private(set) var waypoint: CLLocationCoordinate2D?
    var totalDistance: CLLocationDistance { legs.reduce(0) { $0 + $1.distance } }
    var totalExpectedTravelTime: TimeInterval { legs.reduce(0) { $0 + $1.expectedTravelTime } }
    var steps: [MKRoute.Step] { legs.flatMap(\.steps) }
    @Published private(set) var stopover: Toilet?
    func calculate(from location: CLLocation, destinations: [Toilet], stopover: Toilet?) async {
        await calculate(from: location, destinations: destinations, via: stopover?.coordinate)
        if waypoint?.latitude == stopover?.latitude && waypoint?.longitude == stopover?.longitude { self.stopover = stopover }
    }
    @Published var destination: Toilet?
    @Published var origin: CLLocationCoordinate2D?
    @Published var loading = false
    @Published var error: String?
    private var directions: MKDirections?
    private var requestID = UUID()
    private var timeoutTask: Task<Void, Never>?
    private let timeoutNanoseconds: UInt64
    private let calculateRoutes: (MKDirections) async throws -> [MKRoute]

    init(timeoutNanoseconds: UInt64 = 25_000_000_000,
         calculateRoutes: @escaping (MKDirections) async throws -> [MKRoute] = { try await $0.calculate().routes }) {
        self.timeoutNanoseconds = timeoutNanoseconds
        self.calculateRoutes = calculateRoutes
    }

    func cancel() {
        requestID = UUID()
        timeoutTask?.cancel(); timeoutTask = nil
        directions?.cancel(); directions = nil
        loading = false
    }
    func reset() {
        cancel()
        route = nil; legs = []; waypoint = nil; stopover = nil
        error = nil; destination = nil; origin = nil
    }
    func calculate(from location: CLLocation, destinations: [Toilet], via waypoint: CLLocationCoordinate2D? = nil) async {
        reset()
        guard CLLocationCoordinate2DIsValid(location.coordinate),
              let target = RouteSelection.nearest(in: destinations, to: location),
              let plan = WalkingRoutePlan.legs(from: location.coordinate, to: target.coordinate, via: waypoint) else {
            error = "Няма налични места за този маршрут."
            return
        }
        destination = target; origin = location.coordinate; self.waypoint = waypoint
        loading = true
        let id = requestID
        // One deadline for the entire trip, not a fresh timeout per leg.
        timeoutTask = Task { [weak self, timeoutNanoseconds] in
            do { try await Task.sleep(nanoseconds: timeoutNanoseconds) } catch { return }
            guard let self, self.requestID == id, self.loading else { return }
            self.cancel()
            self.error = "Изчисляването отнема твърде дълго. Натиснете „Опитай отново“."
        }
        defer {
            if id == requestID {
                timeoutTask?.cancel(); timeoutTask = nil
                directions?.cancel(); directions = nil
                loading = false
            }
        }
        do {
            var completed: [MKRoute] = []
            for leg in plan {
                try Task.checkCancellation()
                guard id == requestID else { return }
                let request = MKDirections.Request()
                request.source = MKMapItem(placemark: MKPlacemark(coordinate: leg.origin))
                request.destination = MKMapItem(placemark: MKPlacemark(coordinate: leg.destination))
                request.transportType = .walking
                request.requestsAlternateRoutes = false
                let service = MKDirections(request: request)
                directions = service
                let candidates = try await withTaskCancellationHandler {
                    try await calculateRoutes(service)
                } onCancel: { [self] in
                    Task { @MainActor in
                        guard self.requestID == id else { return }
                        self.cancel()
                    }
                }
                try Task.checkCancellation()
                guard id == requestID else { return }
                guard let best = candidates.min(by: { $0.expectedTravelTime < $1.expectedTravelTime }) else {
                    error = "За това място не е намерен пешеходен маршрут."
                    return
                }
                completed.append(best)
            }
            // Publish atomically; a failed second leg never appears as a complete trip.
            legs = completed; route = completed.first
        } catch is CancellationError { }
        catch {
            guard id == requestID, !Task.isCancelled else { return }
            if let mapError = error as? MKError, mapError.code == .directionsNotFound {
                self.error = "За това място няма наличен пешеходен маршрут. Опитайте друго място от картата."
            } else {
                self.error = "Маршрутът не може да бъде зареден. Проверете интернет връзката и натиснете „Опитай отново“."
            }
        }
    }
}

struct RouteView: View {
    let destinations: [Toilet]
    let nearest: Bool
    var destinationSymbol = "toilet.fill"
    var category: EventCategory = .toilets
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var sharedLocation: LocationService
    @StateObject private var location = LocationService()
    @StateObject private var walking = WalkingRoute()
    @State private var position: MapCameraPosition = .userLocation(followsHeading: true, fallback: .region(
        MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: 42.497, longitude: 27.473),
                           span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012))))
    @State private var lastRouteLocation: CLLocation?
    @State private var lastRouteDate = Date.distantPast
    @State private var selectedDestination: Toilet?
    @State private var selectedStopover: Toilet?
    @State private var showStopoverPicker = false
    @State private var calculation: Task<Void, Never>?

    private var candidateStopovers: [Toilet] {
        let targetID = (walking.destination ?? selectedDestination ?? destinations.first)?.id
        let allCandidates = store.toilets
            + store.sharedPlaces.map { $0.place.walkingDestination }
            + HealthcareDirectory.places.map(\.walkingDestination)
        var seen = Set<String>()
        return allCandidates.filter { item in
            item.id != targetID
                && CLLocationCoordinate2DIsValid(item.coordinate)
                && seen.insert("\(item.name)|\(String(format: "%.4f,%.4f", item.latitude, item.longitude))").inserted
        }.sorted { a, b in
            let ref = location.location ?? sharedLocation.location
            let da = a.distance(from: ref) ?? .infinity
            let db = b.distance(from: ref) ?? .infinity
            return da == db ? a.name < b.name : da < db
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Map(position: $position, bounds: MapCameraBounds(minimumDistance: 100, maximumDistance: 3000)) {
                    UserAnnotation()
                    if let stop = walking.stopover ?? selectedStopover {
                        Marker("Спирка: \(stop.name)", systemImage: "flag.checkered", coordinate: stop.coordinate).tint(EventTheme.pink)
                    } else if let waypoint = walking.waypoint {
                        Marker("Междинна спирка", systemImage: "flag.checkered", coordinate: waypoint).tint(EventTheme.pink)
                    }
                    if let target = walking.destination { Marker(target.name, coordinate: target.coordinate).tint(category.color) }
                    ForEach(Array(walking.legs.enumerated()), id: \.offset) { index, leg in
                        MapPolyline(leg.polyline).stroke(index == 0 ? category.color : EventTheme.pink, lineWidth: 6)
                    }
                }
                .mapControls { MapCompass(); MapScaleView(); MapUserLocationButton() }
                .frame(minHeight: 180)
                .clipShape(RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.border, lineWidth: 1))
                .padding(.horizontal, 12).padding(.top, 8)
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        if location.isLocating { ProgressView("Определяне на местоположението…") }
                        if walking.loading { ProgressView("Изчисляване на пешеходен маршрут…") }
                        if let message = location.message {
                            Label(message, systemImage: "location.slash").font(.subheadline)
                            if location.denied {
                                Button("Разреши местоположение в Настройки") {
                                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                                }
                            }
                        }
                        if let error = walking.error {
                            Label(error, systemImage: "exclamationmark.triangle.fill")
                                .font(.subheadline).foregroundStyle(.orange)
                                .padding(14).frame(maxWidth: .infinity, alignment: .leading).appCard(cornerRadius: 16)
                        }
                        if (walking.error != nil || location.message != nil) && !location.denied {
                            Button { refresh() } label: {
                                Label("Опитай отново", systemImage: "arrow.clockwise").frame(maxWidth: .infinity)
                            }.buttonStyle(AppSecondaryButtonStyle(color: category.color, ink: category.ink)).disabled(location.isLocating || walking.loading)
                        }
                        if let target = walking.destination {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: destinationSymbol).font(.title2).foregroundStyle(category.ink)
                                    .frame(width: 48, height: 48)
                                    .background(category.ink.opacity(0.09), in: RoundedRectangle(cornerRadius: 16))
                                    .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(target.name).font(.title3.bold())
                                    Text(target.address).font(.subheadline).foregroundStyle(.secondary)
                                }
                            }
                            if target.isDemo { DemoNotice() }
                        }
                        stopoverControl
                        if nearest {
                            Text("Избрано е най-близкото място по права линия сред резултатите от филтрите.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        if !walking.legs.isEmpty {
                            HStack(spacing: 12) {
                                routeMetric(String(format: "%.1f км", walking.totalDistance / 1000), subtitle: walking.legs.count > 1 ? "общо разстояние (\(walking.legs.count) отсечки)" : "разстояние", symbol: "figure.walk")
                                routeMetric("≈ \(max(1, Int(ceil(walking.totalExpectedTravelTime / 60)))) мин", subtitle: "пеша", symbol: "clock")
                            }
                            Text("Позицията Ви се обновява на живо. Маршрутът се обновява при придвижване. След местене на картата натиснете стрелката за местоположение, за да Ви следва отново. Няма гласови инструкции.")
                                .font(.caption).foregroundStyle(.secondary)
                            Text("Стъпка по стъпка").font(.headline).padding(.top, 4)
                            ForEach(Array(walking.steps.filter { !$0.instructions.isEmpty }.enumerated()), id: \.offset) { index, step in
                                HStack(alignment: .top, spacing: 12) {
                                    Text("\(index + 1)").font(.subheadline.bold())
                                        .foregroundStyle(category.ink).frame(width: 36, height: 36)
                                        .background(category.ink.opacity(0.09), in: Circle())
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(step.instructions).font(.subheadline.weight(.medium))
                                            .fixedSize(horizontal: false, vertical: true)
                                        if step.distance > 0 { Text("\(Int(step.distance)) м").font(.caption).foregroundStyle(.secondary) }
                                    }
                                    Spacer(minLength: 0)
                                }.padding(14).frame(maxWidth: .infinity, alignment: .leading).appCard(cornerRadius: 16)
                            }
                        }
                        Text("Маршрутът се показва тук чрез MapKit и изисква интернет. Достъпността за инвалидна количка не е потвърдена.")
                            .font(.caption).foregroundStyle(.secondary)
                    }.frame(maxWidth: .infinity, alignment: .leading).padding()
                }.frame(maxHeight: 350)
            }
            .background(Theme.background)
            .navigationTitle(nearest ? (destinationSymbol == "toilet.fill" ? "До най-близката" : "До най-близкото място") : "Пешеходен маршрут")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Затвори") { dismiss() } }
                ToolbarItem(placement: .primaryAction) { Button("Обнови") { refresh() }.disabled(location.isLocating || walking.loading) }
            }
            .sheet(isPresented: $showStopoverPicker) {
                StopoverPickerSheet(candidates: candidateStopovers, selected: selectedStopover, userLocation: location.location ?? sharedLocation.location) { chosen in
                    withAnimation(reduceMotion ? nil : .spring(response: 0.30, dampingFraction: 0.78)) {
                        selectedStopover = chosen
                    }
                    refresh()
                }
            }
            .onAppear { startNavigation() }
            .onReceive(location.$location) { value in
                guard scenePhase != .background, let value else { return }
                updateRoute(from: value)
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { startNavigation() }
                else if phase == .background {
                    location.stopTracking()
                    calculation?.cancel()
                    walking.cancel()
                    lastRouteLocation = nil
                }
            }
            .onDisappear {
                location.stopTracking()
                calculation?.cancel()
                walking.cancel()
            }
        }
    }
    @ViewBuilder private var stopoverControl: some View {
        if let stop = selectedStopover {
            HStack(spacing: 12) {
                Image(systemName: "flag.checkered")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(EventTheme.pink.gradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text("Спирка по пътя: \(stop.name)").font(.subheadline.bold())
                    if !stop.address.isEmpty {
                        Text(stop.address).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
                Spacer()
                Button {
                    showStopoverPicker = true
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.caption.bold())
                        .frame(width: 34, height: 34)
                        .background(EventTheme.pink.opacity(0.12), in: Circle())
                }.buttonStyle(.plain).accessibilityLabel("Смени междинната спирка")
                Button {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.78)) {
                        selectedStopover = nil
                    }
                    refresh()
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.bold())
                        .frame(width: 34, height: 34)
                        .background(Color.secondary.opacity(0.14), in: Circle())
                }.buttonStyle(.plain).accessibilityLabel("Премахни междинната спирка")
            }
            .padding(12)
            .appCard(cornerRadius: 16)
        } else if !candidateStopovers.isEmpty {
            Button {
                showStopoverPicker = true
            } label: {
                Label("+ Добави спирка по пътя", systemImage: "flag.checkered")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(AppSecondaryButtonStyle(color: category.color, ink: category.ink))
            .disabled(walking.loading)
        }
    }
    private func routeMetric(_ value: String, subtitle: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(value, systemImage: symbol).font(.headline).foregroundStyle(category.ink)
            Text(subtitle).font(.caption).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading).padding(14).appCard(cornerRadius: 16)
    }
    private func startNavigation() {
        location.startTracking()
        // A fresh fix already obtained on the home map can start the route immediately.
        if !walking.loading, let current = [location.location, sharedLocation.location].compactMap({ $0 }).first(where: { RouteSelection.isRecentLocation($0) }) {
            updateRoute(from: current, force: walking.route == nil)
        }
    }
    private func updateRoute(from value: CLLocation, force: Bool = false) {
        guard RouteSelection.isRecentLocation(value), force || !walking.loading else { return }
        if !force, let previous = lastRouteLocation {
            guard Date().timeIntervalSince(lastRouteDate) >= 30,
                  value.distance(from: previous) >= 50 || walking.route == nil else { return }
        }
        // Keep the chosen toilet stable as the user walks; do not switch destinations on each GPS fix.
        if selectedDestination == nil {
            selectedDestination = RouteSelection.nearest(in: destinations, to: value)
        }
        let targets = selectedDestination.map { [$0] } ?? destinations
        let stopover = selectedStopover
        lastRouteLocation = value
        lastRouteDate = Date()
        calculation?.cancel()
        calculation = Task {
            await walking.calculate(from: value, destinations: targets, stopover: stopover)
        }
    }
    private func refresh() {
        if let current = [location.location, sharedLocation.location].compactMap({ $0 }).first(where: { RouteSelection.isRecentLocation($0) }) {
            updateRoute(from: current, force: true)
        } else {
            lastRouteLocation = nil
            location.startTracking()
        }
    }
}

private struct StopoverPickerSheet: View {
    let candidates: [Toilet]
    let selected: Toilet?
    let userLocation: CLLocation?
    let onSelect: (Toilet?) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    private var filtered: [Toilet] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return candidates }
        return candidates.filter { "\($0.name) \($0.address) \($0.kind)".localizedCaseInsensitiveContains(term) }
    }
    var body: some View {
        NavigationStack {
            List {
                if selected != nil {
                    Button(role: .destructive) {
                        onSelect(nil)
                        dismiss()
                    } label: {
                        Label("Премахни междинната спирка", systemImage: "xmark.circle.fill")
                    }
                }
                ForEach(filtered) { item in
                    Button {
                        onSelect(item)
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: item.id == selected?.id ? "checkmark.circle.fill" : "flag.checkered")
                                .foregroundStyle(item.id == selected?.id ? EventTheme.pink : Theme.teal)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.name).font(.headline).foregroundStyle(.primary)
                                if !item.address.isEmpty {
                                    Text(item.address).font(.caption).foregroundStyle(.secondary)
                                }
                                if let dist = item.distance(from: userLocation) {
                                    Text(dist < 1000 ? "\(Int(dist)) м от Вас" : String(format: "%.1f км от Вас", dist / 1000))
                                        .font(.caption2.bold()).foregroundStyle(Theme.teal)
                                }
                            }
                            Spacer()
                        }.padding(.vertical, 4)
                    }
                }
            }
            .searchable(text: $query, prompt: "Търси тоалетна, аптека, магазин…")
            .navigationTitle("Спирка по пътя")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отказ") { dismiss() }
                }
            }
        }.presentationDetents([.medium, .large])
    }
}
