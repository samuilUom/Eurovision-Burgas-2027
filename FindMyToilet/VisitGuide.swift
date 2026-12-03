import Foundation
import Combine
import CoreLocation
import CryptoKit

// Persist AppLanguage.rawValue with @AppStorage(AppLanguage.storageKey) in Track B.
// Only interface labels are translated: place names, reviews and user input stay intact.
enum AppLanguage: String, Codable, CaseIterable, Identifiable {
    case bg, en
    static let storageKey = "app.language.v1"
    var id: String { rawValue }
    var displayName: String { self == .bg ? "Български" : "English" }
    var locale: Locale { Locale(identifier: rawValue) }
    init(preference: String?) {
        let code = preference?.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased().split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map(String.init)
        self = code.flatMap(Self.init(rawValue:)) ?? .bg
    }

    enum Label: CaseIterable {
        case event, map, favorites, profile, more, search, nearby, route, stopover
        case reviews, photos, helpful, addReview, save, cancel, retry, loading
        case open, openingSoon, closed, unknownHours, allDay, health, yes, no
        case openNow, freeOnly, wheelchairAccessible, nonstopOnly
    }
    func text(_ label: Label) -> String {
        let pair: (String, String)
        switch label {
        case .openNow: pair = ("Отворени сега", "Open now")
        case .freeOnly: pair = ("Безплатни", "Free only")
        case .wheelchairAccessible: pair = ("Достъпни с количка", "Wheelchair accessible")
        case .nonstopOnly: pair = ("Само 24/7", "24/7 only")
        case .event: pair = ("Събитие", "Event")
        case .map: pair = ("Карта", "Map")
        case .favorites: pair = ("Любими", "Favorites")
        case .profile: pair = ("Профил", "Profile")
        case .more: pair = ("Още", "More")
        case .search: pair = ("Търси", "Search")
        case .nearby: pair = ("Наблизо", "Nearby")
        case .route: pair = ("Маршрут", "Directions")
        case .stopover: pair = ("Междинна спирка", "Stopover")
        case .reviews: pair = ("Ревюта", "Reviews")
        case .photos: pair = ("Снимки", "Photos")
        case .helpful: pair = ("Полезно", "Helpful")
        case .addReview: pair = ("Добави ревю", "Write a review")
        case .save: pair = ("Запази", "Save")
        case .cancel: pair = ("Отказ", "Cancel")
        case .retry: pair = ("Опитай отново", "Try again")
        case .loading: pair = ("Зареждане…", "Loading…")
        case .open: pair = ("Отворено", "Open")
        case .openingSoon: pair = ("Отваря скоро", "Opening soon")
        case .closed: pair = ("Затворено", "Closed")
        case .unknownHours: pair = ("Неизвестно работно време", "Opening hours unknown")
        case .allDay: pair = ("24/7", "24/7")
        case .health: pair = ("Здраве", "Health")
        case .yes: pair = ("Да", "Yes")
        case .no: pair = ("Не", "No")
        }
        return self == .bg ? pair.0 : pair.1
    }
    func categoryTitle(_ category: EventCategory, grouped: Bool = false) -> String {
        if grouped && category.isHealthcare { return text(.health) }
        let pair: (String, String)
        switch category {
        case .toilets: pair = ("Тоалетни", "Toilets")
        case .restaurants: pair = ("Хапване", "Restaurants")
        case .atms: pair = ("Банкомати", "ATMs")
        case .shopping, .convenience: pair = ("Супермаркети и магазини", "Supermarkets & shops")
        case .hospitals: pair = ("Болници", "Hospitals")
        case .pharmacies: pair = ("Аптеки", "Pharmacies")
        case .fuel: pair = ("Бензиностанции", "Gas stations")
        case .charging: pair = ("Зарядни станции", "EV charging")
        case .transport: pair = ("Транспорт", "Transport")
        }
        return self == .bg ? pair.0 : pair.1
    }
}

struct VisitPlan: Codable, Identifiable, Equatable {
    var id = UUID()
    var title = ""
    var venue = ""
    var startsAt = Date().addingTimeInterval(3600)
    var endsAt = Date().addingTimeInterval(7200)
    var reminder = false
    var isValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && title.count <= 100
            && venue.count <= 200 && startsAt.timeIntervalSince1970.isFinite
            && endsAt.timeIntervalSince1970.isFinite && endsAt > startsAt
    }
    var notificationID: String { "visit-plan.\(id.uuidString)" }
    func reminderDate(after now: Date) -> Date? {
        let date = startsAt.addingTimeInterval(-1800)
        return reminder && isValid && date > now ? date : nil
    }
    static func upcoming(_ plans: [VisitPlan], at now: Date) -> [VisitPlan] {
        plans.filter { $0.isValid && $0.endsAt > now }.sorted {
            $0.startsAt == $1.startsAt ? $0.id.uuidString < $1.id.uuidString : $0.startsAt < $1.startsAt
        }
    }
}

struct PreparationItem: Codable, Identifiable, Equatable {
    var id = UUID()
    var title: String
    var completed = false
}

struct FavoriteMemo: Codable, Equatable {
    var collection = ""
    var note = ""
    var isEmpty: Bool { collection.isEmpty && note.isEmpty }
    var normalized: FavoriteMemo {
        .init(collection: String(collection.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40)),
              note: String(note.trimmingCharacters(in: .whitespacesAndNewlines).prefix(500)))
    }
}

enum WalkingEstimate {
    // Straight-line estimate, not an Apple Maps route or an accessible-path guarantee.
    static func minutes(metres: Double) -> Int? {
        guard metres.isFinite, metres >= 0, metres <= 10_000 else { return nil }
        return max(1, Int(ceil(metres / 75)))
    }
    static func distance(from location: CLLocation?, to coordinate: CLLocationCoordinate2D, now: Date = .now) -> Double? {
        guard let location, location.horizontalAccuracy >= 0, location.horizontalAccuracy <= 1000,
              abs(location.timestamp.timeIntervalSince(now)) < 300,
              CLLocationCoordinate2DIsValid(coordinate) else { return nil }
        return location.distance(from: .init(latitude: coordinate.latitude, longitude: coordinate.longitude))
    }
}

// Device-only planning. Favorite annotations are separately scoped to the signed-in server/account.
// Neither private notes nor the personal programme are uploaded to public place records.
@MainActor
final class VisitGuideStore: ObservableObject {
    @Published private(set) var plans: [VisitPlan] = []
    @Published private(set) var checklist: [PreparationItem] = []
    @Published private(set) var memos: [String: FavoriteMemo] = [:]
    private let defaults: UserDefaults
    private var memoKey: String?
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        plans = Self.read([VisitPlan].self, key: "guide.plans.v1", defaults: defaults) ?? []
        checklist = Self.read([PreparationItem].self, key: "guide.checklist.v1", defaults: defaults) ?? [
            .init(title: "Билетът е подръка", completed: defaults.bool(forKey: "eventGuide.preparation.ticket")),
            .init(title: "Телефонът е зареден", completed: defaults.bool(forKey: "eventGuide.preparation.battery")),
            .init(title: "Имам план за връщане", completed: defaults.bool(forKey: "eventGuide.preparation.return"))
        ]
    }
    func save(_ plan: VisitPlan) -> Bool {
        guard plan.isValid, plans.contains(where: { $0.id == plan.id }) || plans.count < 50 else { return false }
        plans.removeAll { $0.id == plan.id }; plans.append(plan)
        write(plans, key: "guide.plans.v1")
        return true
    }
    func remove(_ plan: VisitPlan) {
        plans.removeAll { $0.id == plan.id }; write(plans, key: "guide.plans.v1")
    }
    func addChecklistItem(_ title: String) {
        let title = String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(100))
        guard !title.isEmpty, checklist.count < 50 else { return }
        checklist.append(.init(title: title)); write(checklist, key: "guide.checklist.v1")
    }
    func toggle(_ item: PreparationItem) {
        guard let index = checklist.firstIndex(where: { $0.id == item.id }) else { return }
        checklist[index].completed.toggle(); write(checklist, key: "guide.checklist.v1")
    }
    func remove(_ item: PreparationItem) {
        checklist.removeAll { $0.id == item.id }; write(checklist, key: "guide.checklist.v1")
    }
    var checklistSummary: String {
        "Моят списък · Eurovision Burgas 2027\n" + checklist.map { "\($0.completed ? "✓" : "□") \($0.title)" }.joined(separator: "\n")
    }
    func activateMemos(server: String, userID: String?) {
        let next = userID.map { id in
            "guide.memos." + SHA256.hash(data: Data((server.lowercased() + "|" + id.lowercased()).utf8)).map { String(format: "%02x", $0) }.joined()
        }
        guard next != memoKey else { return }
        memoKey = next
        memos = next.flatMap { Self.read([String: FavoriteMemo].self, key: $0, defaults: defaults) } ?? [:]
    }
    func saveMemo(_ memo: FavoriteMemo, for id: String) {
        guard let memoKey else { return }
        let value = memo.normalized
        if value.isEmpty { memos.removeValue(forKey: id) } else { memos[id] = value }
        write(memos, key: memoKey)
    }
    private func write<T: Encodable>(_ value: T, key: String) { if let data = try? JSONEncoder().encode(value) { defaults.set(data, forKey: key) } }
    private static func read<T: Decodable>(_ type: T.Type, key: String, defaults: UserDefaults) -> T? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(type, from: $0) }
    }
}


extension VisitPlan {
    func conflicts(in plans: [VisitPlan]) -> [VisitPlan] {
        guard isValid else { return [] }
        return plans.filter { $0.id != id && $0.isValid && startsAt < $0.endsAt && $0.startsAt < endsAt }
            .sorted { $0.startsAt == $1.startsAt ? $0.id.uuidString < $1.id.uuidString : $0.startsAt < $1.startsAt }
    }
}

extension VisitGuideStore {
    var calendarICS: String { calendarICS(at: .now) }
    func calendarICS(at now: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        func escape(_ text: String) -> String {
            text.replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
                .replacingOccurrences(of: "\n", with: "\\n").replacingOccurrences(of: ";", with: "\\;")
                .replacingOccurrences(of: ",", with: "\\,")
        }
        func fold(_ line: String) -> String {
            var result = "", length = 0
            for scalar in line.unicodeScalars {
                let value = String(scalar), bytes = value.utf8.count
                if length + bytes > 75 { result += "\r\n "; length = 1 }
                result += value; length += bytes
            }
            return result
        }
        var lines = ["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Eurovision Burgas//Personal Plans//EN", "CALSCALE:GREGORIAN"]
        for plan in VisitPlan.upcoming(plans, at: now) {
            lines += ["BEGIN:VEVENT", "UID:\(plan.id.uuidString)@eurovision-burgas", "DTSTAMP:\(formatter.string(from: now))",
                      "DTSTART:\(formatter.string(from: plan.startsAt))", "DTEND:\(formatter.string(from: plan.endsAt))",
                      "SUMMARY:\(escape(plan.title))", "LOCATION:\(escape(plan.venue))", "END:VEVENT"]
        }
        lines.append("END:VCALENDAR")
        return lines.map(fold).joined(separator: "\r\n") + "\r\n"
    }
}

extension WalkingEstimate {
    // Greedy straight-line ordering, not a promise of shortest or accessible road routing.
    // Invalid points are excluded; equal distances preserve input order.
    static func collectionOrder<T>(_ places: [T], from origin: CLLocationCoordinate2D,
                                   coordinate: (T) -> CLLocationCoordinate2D) -> [T] {
        guard CLLocationCoordinate2DIsValid(origin) else { return [] }
        var remaining = places.filter { CLLocationCoordinate2DIsValid(coordinate($0)) }
        var current = origin, ordered: [T] = []
        while !remaining.isEmpty {
            let location = CLLocation(latitude: current.latitude, longitude: current.longitude)
            let index = remaining.indices.min { a, b in
                let x = coordinate(remaining[a]), y = coordinate(remaining[b])
                let da = location.distance(from: CLLocation(latitude: x.latitude, longitude: x.longitude))
                let db = location.distance(from: CLLocation(latitude: y.latitude, longitude: y.longitude))
                return da == db ? a < b : da < db
            }!
            let next = remaining.remove(at: index)
            ordered.append(next); current = coordinate(next)
        }
        return ordered
    }
}
