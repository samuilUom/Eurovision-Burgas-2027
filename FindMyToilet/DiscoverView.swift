import SwiftUI
import MapKit

struct DiscoverView: View {
    var onClose: (() -> Void)? = nil
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var location: LocationService
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var query = ""
    @State private var mapMode = true
    @State private var selected: Toilet?
    @State private var showAdd = false
    @State private var nearestRequest: NearestRouteRequest?
    @State private var position: MapCameraPosition = .region(Self.burgas)
    private static let burgas = MKCoordinateRegion(center: .init(latitude: 42.505, longitude: 27.474),
                                                   span: .init(latitudeDelta: 0.055, longitudeDelta: 0.045))
    private func results(at date: Date) -> [Toilet] {
        store.toilets.filter { $0.matchesDiscovery(query: query, at: date) }.sorted {
            if let a = $0.distance(from: location.location), let b = $1.distance(from: location.location), a != b { return a < b }
            return $0.name.localizedCompare($1.name) == .orderedAscending
        }
    }
    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                if geometry.size.height < 600 || dynamicTypeSize.isAccessibilitySize {
                    ScrollView {
                        discoveryContent(resultHeight: max(240, geometry.size.height * 0.55))
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .refreshable { await store.refresh() }
                } else {
                    discoveryContent(resultHeight: nil)
                }
            }
            .background(Theme.background)
            .navigationTitle("Тоалетни")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 12) {
                        if let onClose {
                            Button(action: onClose) { Image(systemName: "chevron.left") }
                                .accessibilityLabel("Назад към събитието")
                        }
                        Button { Task { await store.refresh() } } label: { Image(systemName: "arrow.clockwise") }
                            .accessibilityLabel("Обнови данните").disabled(!store.configured || store.busy)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAdd = true } label: { Label("Добави", systemImage: "plus") }.disabled(!store.canSave)
                }
            }
            .sheet(item: $selected) { ToiletDetailView(toilet: $0) }
            .sheet(isPresented: $showAdd) { ToiletEditor(existing: nil) }
            .sheet(item: $nearestRequest) { request in
                RouteView(destinations: request.destinations, nearest: true)
            }
            .onChange(of: location.location) { _, newLocation in
                guard let newLocation else { return }
                withAnimation { position = .region(.init(center: newLocation.coordinate, span: .init(latitudeDelta: 0.025, longitudeDelta: 0.025))) }
            }
        }
    }
    private func discoveryContent(resultHeight: CGFloat?) -> some View {
        VStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Наблизо, когато ти трябва.").font(.title2.bold())
                        Label("Бургас", systemImage: "location.fill")
                            .font(.caption.weight(.semibold)).foregroundStyle(Theme.teal)
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .background(Theme.softTeal, in: Capsule())
                    }
                    Spacer(minLength: 0)
                }
                if !store.configured && !store.starting { DemoNotice() }
                if let status = store.syncStatus { Text(status).font(.caption).foregroundStyle(.secondary) }
                HStack {
                    Image(systemName: "magnifyingglass").font(.body.weight(.medium)).foregroundStyle(Theme.teal)
                    TextField("Място или район", text: $query).submitLabel(.search)
                    if !query.isEmpty {
                        Button { query = "" } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                                .frame(width: 44, height: 44)
                        }.accessibilityLabel("Изчисти търсенето")
                    }
                }
                .padding(.leading, 14).padding(.trailing, query.isEmpty ? 14 : 2)
                .frame(minHeight: 48).appCard(cornerRadius: 16)
                Label("Отворени или отварят до 1 час", systemImage: "clock.badge.checkmark")
                    .font(.caption.weight(.medium)).foregroundStyle(Theme.teal)
                Text("Без график? Показваме мястото с обозначени неизвестни часове.")
                    .font(.caption2).foregroundStyle(.secondary)
                Picker("Изглед", selection: $mapMode) {
                    Text("Карта").tag(true)
                    Text("Списък").tag(false)
                }.pickerStyle(.segmented)
            }.padding(.horizontal)

            if let message = location.message {
                VStack(alignment: .leading, spacing: 6) {
                    Text(message).font(.caption)
                    if location.denied {
                        Button("Отвори Настройки") {
                            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                        }.font(.caption.bold())
                    }
                }.padding(.horizontal).frame(maxWidth: .infinity, alignment: .leading)
            }
            TimelineView(.periodic(from: .now, by: 60)) { context in
                let places = results(at: context.date)
                VStack(spacing: 8) {
                    HStack {
                        Label("\(places.count) места", systemImage: "mappin.and.ellipse")
                            .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        Spacer()
                        Button { location.request() } label: {
                            Label(location.isLocating ? "Търсене…" : "Около мен", systemImage: "location")
                                .frame(minHeight: 44).contentShape(Rectangle())
                        }.font(.subheadline.weight(.semibold)).disabled(location.isLocating)
                    }.padding(.horizontal)
                    Button {
                        nearestRequest = NearestRouteRequest(destinations: places)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "figure.walk")
                            Text("До най-близката тоалетна")
                            Spacer(minLength: 0)
                            Image(systemName: "arrow.up.right").font(.subheadline.weight(.semibold))
                        }.frame(maxWidth: .infinity)
                    }
                    .buttonStyle(AppPrimaryButtonStyle()).disabled(places.isEmpty).padding(.horizontal)
                    if store.starting || (store.busy && !store.catalogueLoaded) {
                        ProgressView("Зареждане на местата…").padding(8)
                    } else if !store.catalogueLoaded {
                        VStack(spacing: 8) {
                            Text("Не успяхме да заредим местата.").font(.subheadline)
                            Button("Опитай отново") { Task { await store.refresh() } }.disabled(store.busy)
                        }.padding(8)
                    } else if places.isEmpty {
                        VStack(spacing: 8) {
                            Text(store.toilets.isEmpty ? "Още няма добавени тоалетни" : "Няма отворени или отварящи скоро места").font(.headline)
                            if store.toilets.isEmpty {
                                if store.canSave {
                                    Button("Добави първата тоалетна") { showAdd = true }
                                } else {
                                    Text("Отворете „Профил“ и влезте, за да добавите първото място.")
                                        .font(.caption).multilineTextAlignment(.center)
                                }
                            } else {
                                if !query.isEmpty { Button("Изчисти търсенето") { query = "" } }
                            }
                        }.padding(8)
                    }
                    if mapMode {
                        Map(position: $position) {
                            if location.location != nil { UserAnnotation() }
                            ForEach(places) { toilet in
                                Annotation(toilet.name, coordinate: toilet.coordinate) {
                                    Button { selected = toilet } label: {
                                        Image(systemName: "toilet.fill")
                                            .font(.headline).foregroundStyle(.white)
                                            .frame(width: 44, height: 44).background(Theme.teal, in: Circle())
                                            .overlay(Circle().stroke(.white, lineWidth: 3))
                                            .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
                                    }.accessibilityLabel("\(toilet.name), подробности")
                                }
                            }
                        }
                        .mapStyle(.standard(pointsOfInterest: .excludingAll))
                        .frame(height: resultHeight)
                        .frame(minHeight: 180, maxHeight: .infinity)
                        .mapControls { MapCompass(); MapScaleView() }
                        .overlay(alignment: .topTrailing) {
                            Button { withAnimation { position = .region(Self.burgas) } } label: {
                                Label("Бургас", systemImage: "map").font(.caption.bold()).padding(.horizontal, 12).frame(minHeight: 44)
                            }.background(.regularMaterial, in: Capsule()).padding(12)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 22))
                        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.border, lineWidth: 1))
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                    } else {
                        if resultHeight == nil {
                            ScrollView { resultList(places) }
                                .refreshable { await store.refresh() }
                        } else {
                            resultList(places)
                        }
                    }
                }
            }
        }
    }
    private func resultList(_ places: [Toilet]) -> some View {
        LazyVStack(spacing: 12) {
            if location.location == nil {
                Text("По име • разрешете позицията за подредба по разстояние")
                    .font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
            }
            ForEach(places) { toilet in
                Button { selected = toilet } label: { ToiletCard(toilet: toilet) }.buttonStyle(.plain)
            }
        }.padding(.horizontal).padding(.bottom)
    }

}

struct FavoritesView: View {
    var body: some View {
        NavigationStack { FavoritesContentView() }
    }
}

struct FavoritesContentView: View {
    var body: some View { FavoriteOrganizerView() }
}
