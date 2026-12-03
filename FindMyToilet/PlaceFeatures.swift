import Foundation

// A small, typed vocabulary shared by the editor, detail cards and database validation.
enum PlaceFeature: String, CaseIterable, Identifiable {
    case phone, menu, booking, cuisine, price, dietary, seating, bank, services, currencies, access
    case shopType, payment, languages, fuels, facilities, connectors, power, operatorName, parking, routes
    var id: String { rawValue }
    var title: String {
        switch self {
        case .phone: return "Телефон"
        case .menu: return "Меню"
        case .booking: return "Резервации"
        case .cuisine: return "Кухня"
        case .price: return "Ценови клас"
        case .dietary: return "Хранене"
        case .seating: return "Места"
        case .bank: return "Банка"
        case .services: return "Услуги"
        case .currencies: return "Валути"
        case .access: return "Достъп"
        case .shopType: return "Вид магазин"
        case .payment: return "Плащане"
        case .languages: return "Езици"
        case .fuels: return "Горива"
        case .facilities: return "Удобства"
        case .connectors: return "Конектори"
        case .power: return "Мощност (kW)"
        case .operatorName: return "Оператор"
        case .parking: return "Паркиране"
        case .routes: return "Линии"
        }
    }
    var symbol: String {
        switch self {
        case .phone: return "phone.fill"
        case .menu, .cuisine, .dietary: return "fork.knife"
        case .booking: return "calendar"
        case .price, .currencies, .payment: return "creditcard"
        case .bank: return "building.columns"
        case .connectors, .power: return "bolt.fill"
        case .fuels: return "fuelpump.fill"
        case .routes: return "bus.fill"
        case .languages: return "character.bubble"
        case .parking: return "parkingsign.circle"
        case .access: return "door.left.hand.open"
        default: return "info.circle"
        }
    }
    var isURL: Bool { self == .menu || self == .booking }
    var placeholder: String {
        switch self {
        case .menu, .booking: return "https://…"
        case .power: return "Напр. 22 / 50 / 150"
        case .connectors: return "Напр. Type 2, CCS2"
        case .price: return "€ / €€ / €€€ / €€€€"
        case .routes: return "Потвърдени линии за тази спирка"
        case .access: return "Вход, етаж или условия за достъп"
        default: return "Само ако е потвърдено"
        }
    }
    static func fields(for category: EventCategory) -> [PlaceFeature] {
        switch category.section {
        case .restaurants: return [.phone, .menu, .booking, .cuisine, .price, .dietary, .seating, .access]
        case .atms: return [.bank, .services, .currencies, .access]
        case .shopping, .convenience: return [.phone, .shopType, .payment, .facilities, .access]
        case .hospitals, .pharmacies: return [.phone, .services, .languages, .access]
        case .fuel: return [.phone, .fuels, .facilities, .payment, .access]
        case .charging: return [.operatorName, .connectors, .power, .payment, .parking, .access]
        case .transport: return [.routes, .access, .facilities]
        case .toilets: return []
        }
    }
}

enum PlaceFeatures {
    static func normalized(_ values: [String: String], category: EventCategory) -> [String: String] {
        let allowed = Set(PlaceFeature.fields(for: category).map(\.rawValue))
        return values.reduce(into: [:]) { result, pair in
            let text = pair.value.trimmingCharacters(in: .whitespacesAndNewlines)
            if allowed.contains(pair.key), !text.isEmpty { result[pair.key] = text }
        }
    }
    static func isValid(_ values: [String: String], category: EventCategory) -> Bool {
        let allowed = Set(PlaceFeature.fields(for: category).map(\.rawValue))
        guard let encoded = try? JSONEncoder().encode(values), encoded.count <= 9000 else { return false }
        return values.count <= 12 && values.allSatisfy { key, value in
            guard allowed.contains(key), let field = PlaceFeature(rawValue: key),
                  !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  value.count <= (field.isURL ? 1024 : 200) else { return false }
            return !field.isURL || SavedCityPlace.safeWebsite(value) != nil
        }
    }
}
