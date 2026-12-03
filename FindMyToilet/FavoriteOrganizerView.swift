import SwiftUI
import MapKit

private struct GuideFavorite: Identifiable {
    let id: String
    let name: String
    let address: String
    let category: EventCategory
    let coordinate: CLLocationCoordinate2D
    var toilet: Toilet?
    var place: CityPlace?
    var mapLink: String {
        var url = URLComponents(string: "https://maps.apple.com/")!
        url.queryItems = [.init(name: "ll", value: "\(coordinate.latitude),\(coordinate.longitude)"), .init(name: "q", value: name)]
        return url.url?.absoluteString ?? ""
    }
}

struct FavoriteOrganizerView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var guide: VisitGuideStore
    @EnvironmentObject private var location: LocationService
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var category: EventCategory?
    @State private var collection: String?
    @State private var nearestFirst = false
    @State private var walkingTourMode = false
    @State private var showMap = false
    @State private var selected: GuideFavorite?
    @State private var editing: GuideFavorite?
    private var all: [GuideFavorite] {
        store.favoriteToilets.map { .init(id: "toilet:\($0.id)", name: $0.name, address: $0.address,
            category: .toilets, coordinate: $0.coordinate, toilet: $0) }
        + store.displayedCityFavorites.map { saved in
            let place = store.sharedPlaces.first(where: { $0.id == saved.sourceID && saved.source == .community })?.place ?? saved.place
            return .init(id: "city:\(saved.id)", name: place.name, address: place.address, category: place.category,
                         coordinate: place.coordinate, place: place)
        }
    }
    private var collections: [String] {
        Array(Set(all.compactMap { guide.memos[$0.id]?.collection }.filter { !$0.isEmpty })).sorted()
    }
    private var visible: [GuideFavorite] {
        let filtered = all.filter { value in
            (category == nil || value.category.navigationGroup == category)
                && (collection == nil || guide.memos[value.id]?.collection == collection)
        }.sorted { a, b in
            if nearestFirst {
                let da = WalkingEstimate.distance(from: location.location, to: a.coordinate) ?? .infinity
                let db = WalkingEstimate.distance(from: location.location, to: b.coordinate) ?? .infinity
                if da != db { return da < db }
            }
            let order = a.name.localizedStandardCompare(b.name)
            return order == .orderedSame ? a.id < b.id : order == .orderedAscending
        }
        guard walkingTourMode else { return filtered }
        let origin = location.location?.coordinate ?? CitySearchArea.burgas.center
        return WalkingEstimate.collectionOrder(filtered, from: origin, coordinate: \.coordinate)
    }
    private var shareSummary: String {
        "\(collection ?? "Моите места") · Eurovision Burgas 2027\n\n" + visible.map {
            "\($0.name) · \($0.category.title)\n\($0.address)\n\($0.mapLink)"
        }.joined(separator: "\n\n")
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .center, spacing: 14) {
                    Image(systemName: "heart.fill")
                        .font(.title2.weight(.semibold)).foregroundStyle(.white)
                        .frame(width: 52, height: 52)
                        .background(EventTheme.pink.gradient, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                        .shadow(color: EventTheme.pink.opacity(0.28), radius: 7, y: 3)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Твоят Бургас").font(.title2.bold()).foregroundStyle(.primary)
                        Text("\(all.count) места · създай своя разходка")
                            .font(.subheadline.weight(.medium)).foregroundStyle(EventTheme.ink)
                            .contentTransition(.numericText())
                        Text("Задръж място или натисни папката, за да добавиш колекция и лична бележка.").font(.caption).foregroundStyle(.secondary)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading).padding(20).appCard(cornerRadius: 26)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        CategoryChip(category: nil, selected: category == nil, count: all.count) { category = nil }
                        ForEach(EventCategory.navigationCategories) { value in
                            CategoryChip(category: value, selected: category == value,
                                count: all.filter { $0.category.navigationGroup == value }.count) { category = value }
                        }
                    }
                }
                if !collections.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            collectionChip(title: "Всички колекции", active: collection == nil, count: all.count) {
                                collection = nil
                            }
                            ForEach(collections, id: \.self) { name in
                                let itemCount = all.filter { guide.memos[$0.id]?.collection == name }.count
                                collectionChip(title: name, active: collection == name, count: itemCount) {
                                    collection = collection == name ? nil : name
                                }
                            }
                        }
                    }
                }
                ViewThatFits(in: .horizontal) {
                    HStack { collectionMenu; Spacer(); displayControls }
                    VStack(alignment: .leading) { collectionMenu; displayControls }
                }
                if visible.count >= 2 {
                    Button {
                        withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.78)) {
                            walkingTourMode.toggle()
                        }
                        if walkingTourMode && location.location == nil {
                            location.request()
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: walkingTourMode ? "figure.walk.motion" : "point.topleft.down.curvedto.point.bottomright.up")
                                .symbolEffect(.bounce, value: walkingTourMode)
                            Text(walkingTourMode ? "Подредени като маршрут за разходка (1 → \(visible.count))" : "Подреди като маршрут за разходка")
                            Spacer()
                            if walkingTourMode {
                                Image(systemName: "checkmark.circle.fill")
                            }
                        }
                        .font(.subheadline.bold())
                        .padding(.horizontal, 16).padding(.vertical, 12)
                        .frame(maxWidth: .infinity)
                        .foregroundStyle(walkingTourMode ? .white : EventTheme.ink)
                        .background(
                            walkingTourMode ? AnyShapeStyle(EventTheme.accent.gradient) : AnyShapeStyle(EventTheme.ink.opacity(0.09)),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(walkingTourMode ? Color.white.opacity(0.20) : EventTheme.ink.opacity(0.16), lineWidth: 1)
                        )
                    }.buttonStyle(CardPressButtonStyle(scale: 0.97))
                }
                if (nearestFirst || walkingTourMode) && location.location == nil {
                    Button { location.request() } label: { Label("Използвай местоположението ми за подреждане", systemImage: "location") }
                        .font(.subheadline)
                }
                if let message = location.message, (nearestFirst || walkingTourMode) { Text(message).font(.caption).foregroundStyle(.secondary) }
                if store.profile == nil && store.configured {
                    Text("Влез от „Профил“, за да запазваш места и лични бележки.").font(.subheadline).foregroundStyle(.secondary)
                }
                if let status = store.cityFavoritesStatus { Text(status).font(.caption).foregroundStyle(.secondary) }
                if visible.isEmpty {
                    ContentUnavailableView("Място за твоите любими", systemImage: "heart",
                        description: Text("Запази място от картата или избери друга колекция."))
                } else if showMap {
                    FavoriteCollectionMap(values: visible, walkingTour: walkingTourMode, selected: $selected)
                        .frame(height: 370).clipShape(RoundedRectangle(cornerRadius: 24))
                        .transition(.opacity.combined(with: .scale(scale: 0.98)))
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(Array(visible.enumerated()), id: \.element.id) { index, value in
                            favoriteRow(value, stepNumber: walkingTourMode ? index + 1 : nil)
                                .transition(.asymmetric(
                                    insertion: .opacity,
                                    removal: .scale(scale: 0.94).combined(with: .opacity)
                                ))
                        }
                    }
                    .animation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.80), value: visible.map(\.id))
                }
                if !visible.isEmpty {
                    ShareLink(item: shareSummary) { Label("Сподели тези \(visible.count) места", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity) }
                        .buttonStyle(AppSecondaryButtonStyle(color: EventTheme.accent, ink: EventTheme.ink))
                    Text("Споделят се имена, адреси и връзки към картата. Личните бележки остават само за теб.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Text("Колекциите и бележките са лични за този профил и този телефон. Самите любими места се синхронизират както досега.")
                    .font(.caption).foregroundStyle(.secondary)
            }.padding(16)
        }.background(Theme.background).navigationTitle("Любими").navigationBarTitleDisplayMode(.inline)
            .tint(EventTheme.ink)
            .sheet(item: $selected) { value in
                if let toilet = value.toilet { ToiletDetailView(toilet: toilet) }
                else if let place = value.place { CityPlaceDetailView(place: place) }
            }
            .sheet(item: $editing) { value in
                FavoriteMemoEditor(id: value.id, name: value.name, suggestions: collections, memo: guide.memos[value.id] ?? .init())
            }
            .onChange(of: store.transitScope + (store.userID ?? "")) { _, _ in editing = nil; selected = nil; collection = nil }
            .refreshable { await store.refresh(); await store.refreshCityFavorites() }
            .storeError()
    }
    private var collectionMenu: some View {
        Menu {
            Button("Всички колекции") { collection = nil }
            ForEach(collections, id: \.self) { name in Button(name) { collection = name } }
        } label: { Label(collection ?? "Всички колекции", systemImage: "folder").font(.subheadline.bold()).frame(minHeight: 44) }
    }
    private var displayControls: some View {
        HStack(spacing: 18) {
            Menu {
                Button("По име", systemImage: "textformat.abc") {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.30, dampingFraction: 0.78)) { nearestFirst = false }
                }
                Button("Най-близо", systemImage: "location") {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.30, dampingFraction: 0.78)) { nearestFirst = true }
                    location.request()
                }
            } label: { Image(systemName: nearestFirst ? "location.fill" : "arrow.up.arrow.down").frame(width: 44, height: 44) }
                .accessibilityLabel("Подреди: \(nearestFirst ? "най-близо" : "по име")")
            Button {
                withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.80)) {
                    showMap.toggle()
                }
            } label: {
                Image(systemName: showMap ? "list.bullet" : "map")
                    .symbolEffect(.bounce, value: showMap)
                    .frame(width: 44, height: 44)
            }
                .accessibilityLabel(showMap ? "Покажи списък" : "Всички любими на карта")
        }
    }
    private func collectionChip(title: String, active: Bool, count: Int, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.78)) {
                action()
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: active ? "folder.fill" : "folder")
                    .symbolEffect(.bounce, value: active)
                Text(title)
                Text("\(count)")
                    .font(.caption2.bold().monospacedDigit())
                    .padding(.horizontal, 6).padding(.vertical, 2)
                    .background(active ? Color.white.opacity(0.24) : EventTheme.ink.opacity(0.12), in: Capsule())
            }
            .font(.caption.bold())
            .padding(.horizontal, 12).frame(minHeight: 38)
            .foregroundStyle(active ? .white : EventTheme.ink)
            .background(active ? AnyShapeStyle(EventTheme.accent.gradient) : AnyShapeStyle(EventTheme.ink.opacity(0.08)), in: Capsule())
        }
        .buttonStyle(CardPressButtonStyle(scale: 0.96))
        .accessibilityAddTraits(active ? .isSelected : [])
    }
    private func favoriteRow(_ value: GuideFavorite, stepNumber: Int? = nil) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { selected = value } label: {
                HStack(spacing: 14) {
                    ZStack(alignment: .topLeading) {
                        Image(systemName: value.category.symbol).font(.title3.weight(.semibold)).foregroundStyle(.white)
                            .frame(width: 50, height: 52)
                            .background(value.category.color.gradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .shadow(color: value.category.color.opacity(0.22), radius: 5, y: 2)
                        if let stepNumber {
                            Text("\(stepNumber)")
                                .font(.caption2.bold().monospacedDigit())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(EventTheme.pink, in: Capsule())
                                .offset(x: -5, y: -5)
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text(value.name).font(.headline).foregroundStyle(.primary)
                        Text(value.address).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                        WalkingDistanceBadge(coordinate: value.coordinate)
                        if value.category != .transport {
                            TimelineView(.periodic(from: .now, by: 60)) { context in
                                AvailabilityBadge(availability: value.toilet?.availability(at: context.date)
                                    ?? value.place?.availability(at: context.date) ?? .unknown)
                            }
                        }
                        if value.place?.hasKnown24HourSchedule == true {
                            Label("24/7", systemImage: "moon.stars.fill").font(.caption.bold()).foregroundStyle(value.category.ink)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                }.padding(16).contentShape(Rectangle())
            }.buttonStyle(CardPressButtonStyle())
            Divider().padding(.horizontal, 16)
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 5) {
                    if let memo = guide.memos[value.id] {
                        if !memo.collection.isEmpty {
                            Label(memo.collection, systemImage: "folder.fill")
                                .font(.caption.bold()).foregroundStyle(EventTheme.ink)
                                .padding(.horizontal, 9).padding(.vertical, 4)
                                .background(EventTheme.ink.opacity(0.10), in: Capsule())
                        }
                        if !memo.note.isEmpty { Text(memo.note).font(.subheadline).foregroundStyle(.secondary).lineLimit(3) }
                    } else {
                        Text(value.category.title)
                            .font(.caption.weight(.semibold)).foregroundStyle(value.category.ink)
                            .padding(.horizontal, 9).padding(.vertical, 4)
                            .background(value.category.ink.opacity(0.09), in: Capsule())
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
                Button { editing = value } label: {
                    Image(systemName: "folder.badge.plus")
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 40, height: 40)
                        .background(EventTheme.ink.opacity(0.08), in: Circle())
                }
                    .accessibilityLabel("Колекция и бележка за \(value.name)").disabled(store.profile == nil)
                Button { remove(value) } label: {
                    Image(systemName: "heart.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(EventTheme.pink)
                        .frame(width: 40, height: 40)
                        .background(EventTheme.pink.opacity(0.10), in: Circle())
                }
                    .accessibilityLabel("Премахни \(value.name) от любими")
                    .disabled(value.toilet != nil ? !store.canSave : !store.canSaveCityFavorite)
            }.padding(.horizontal, 16).padding(.vertical, 10)
        }.appCard().contextMenu {
            Button("Колекция и бележка", systemImage: "folder") { editing = value }.disabled(store.profile == nil)
            Button("Премахни от любими", systemImage: "heart.slash", role: .destructive) {
                remove(value)
            }.disabled(value.toilet != nil ? !store.canSave : !store.canSaveCityFavorite)
        }
    }
    private func remove(_ value: GuideFavorite) {
        Task {
            if let toilet = value.toilet { await store.toggleFavorite(toilet.id) }
            else if let place = value.place { await store.toggleCityFavorite(place) }
        }
    }
}

private struct FavoriteCollectionMap: View {
    let values: [GuideFavorite]
    var walkingTour = false
    @Binding var selected: GuideFavorite?
    @State private var selection: String?
    var body: some View {
        Map(selection: $selection) {
            if walkingTour && values.count >= 2 {
                MapPolyline(coordinates: values.map(\.coordinate))
                    .stroke(EventTheme.pink, style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [8, 6]))
            }
            ForEach(Array(values.enumerated()), id: \.element.id) { index, value in
                Marker(walkingTour ? "\(index + 1). \(value.name)" : value.name,
                       systemImage: value.category.symbol,
                       coordinate: value.coordinate)
                    .tint(value.category.color)
                    .tag(value.id)
            }
        }.mapStyle(.standard(pointsOfInterest: .excludingAll)).mapControls { MapCompass(); MapScaleView() }
            .onChange(of: selection) { _, id in
                if let id { selected = values.first { $0.id == id }; selection = nil }
            }
    }
}

private struct FavoriteMemoEditor: View {
    @EnvironmentObject private var guide: VisitGuideStore
    @Environment(\.dismiss) private var dismiss
    let id: String
    let name: String
    let suggestions: [String]
    @State var memo: FavoriteMemo
    var body: some View {
        NavigationStack {
            Form {
                Section(name) {
                    TextField("Колекция, например „Преди шоуто“", text: $memo.collection)
                    if !suggestions.isEmpty {
                        Menu("Избери съществуваща колекция") { ForEach(suggestions, id: \.self) { name in Button(name) { memo.collection = name } } }
                    }
                    TextField("Лична бележка", text: $memo.note, axis: .vertical).lineLimit(3...8)
                    Text("До 40 знака за колекция и 500 за бележка. Само на този телефон; не се вижда от другите.").font(.caption).foregroundStyle(.secondary)
                }
            }.navigationTitle("Моето място").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Отказ") { dismiss() } }
                    ToolbarItem(placement: .confirmationAction) { Button("Запази") { guide.saveMemo(memo, for: id); dismiss() }
                        .disabled(memo.collection.count > 40 || memo.note.count > 500) }
                }
        }.tint(EventTheme.ink)
    }
}
