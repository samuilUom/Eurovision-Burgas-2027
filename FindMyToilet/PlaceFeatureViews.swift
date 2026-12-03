import SwiftUI
import AVFoundation

struct ClosingSoonNotice: View {
    let hours: [OpeningInterval]?
    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            if let minutes = OpeningSchedule.closingSoonMinutes(hours, at: context.date) {
                Label("Затваря след около \(minutes) мин · по график", systemImage: "clock.badge.exclamationmark")
                    .font(.subheadline.bold()).foregroundStyle(.orange)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(14)
                    .background(Color.orange.opacity(0.11), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.orange.opacity(0.24), lineWidth: 1))
            }
        }
    }
}

struct PlaceFeaturesEditor: View {
    let category: EventCategory
    @Binding var values: [String: String]
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Полезни подробности", systemImage: category.symbol).font(.headline).foregroundStyle(category.ink)
            Text("Попълни само провереното. Празното поле означава „няма информация“, а не „няма услуга“.")
                .font(.caption).foregroundStyle(.secondary)
            ForEach(PlaceFeature.fields(for: category)) { field in
                VStack(alignment: .leading, spacing: 6) {
                    Label(field.title, systemImage: field.symbol).font(.subheadline.weight(.semibold))
                    TextField(field.placeholder, text: Binding(get: { values[field.rawValue] ?? "" }, set: { values[field.rawValue] = $0 }))
                        .textInputAutocapitalization(field.isURL ? .never : .sentences)
                        .keyboardType(field.isURL ? .URL : field == .phone ? .phonePad : .default)
                        .autocorrectionDisabled(field.isURL || field == .phone)
                        .padding(12).background(Theme.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }.padding(18).appCard()
    }
}

struct PlaceFeaturesCard: View {
    let place: CityPlace
    private var fields: [PlaceFeature] {
        PlaceFeature.fields(for: place.category).filter { !(place.features?[$0.rawValue] ?? "").isEmpty }
    }
    var body: some View {
        if !fields.isEmpty {
            VStack(alignment: .leading, spacing: 16) {
                Label("На място", systemImage: place.category.symbol).font(.headline).foregroundStyle(place.category.ink)
                ForEach(fields) { field in
                    if let value = place.features?[field.rawValue] {
                        HStack(alignment: .top, spacing: 14) {
                            Image(systemName: field.symbol)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(width: 38, height: 38)
                                .background(place.category.color.gradient, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(field.title.uppercased()).font(.caption2.bold()).tracking(0.6).foregroundStyle(.secondary)
                                if field.isURL, let safe = SavedCityPlace.safeWebsite(value), let url = URL(string: safe) {
                                    Link(destination: url) {
                                        Label("Отвори \(field.title.lowercased())", systemImage: "arrow.up.right.circle.fill")
                                            .font(.subheadline.bold())
                                    }
                                } else if field == .phone, let url = place.phoneURL {
                                    Link(destination: url) {
                                        Label(value, systemImage: "phone.fill").font(.subheadline.bold())
                                    }
                                } else {
                                    Text(value).font(.subheadline.weight(.semibold)).textSelection(.enabled)
                                }
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(12)
                        .background(place.category.ink.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
                Text("Информация от общността. Потвърди условията с мястото преди посещение.")
                    .font(.caption).foregroundStyle(.secondary)
                if place.category == .charging {
                    Text("Конекторите и мощността не показват свободни зарядни места в реално време.").font(.caption).foregroundStyle(.secondary)
                }
            }.padding(20).appCard()
        }
    }
}

struct VisitorHelpView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var synthesizer = AVSpeechSynthesizer()
    @State private var speakingIndex: Int?
    @State private var speechResetTask: Task<Void, Never>?
    @State private var query = ""
    @State private var selectedGroup: String?
    private struct PhraseItem: Identifiable {
        let id: Int
        let group: String
        let bg: String
        let en: String
        let phonetic: String
    }
    private let groups = ["Основни", "Транспорт", "Здраве"]
    private let phrases: [PhraseItem] = [
        .init(id: 0, group: "Основни", bg: "Къде е входът?", en: "Where is the entrance?", phonetic: "Kade e vhodat?"),
        .init(id: 1, group: "Основни", bg: "Къде е най-близката тоалетна?", en: "Where is the nearest toilet?", phonetic: "Kade e nay-blizkata toaletna?"),
        .init(id: 2, group: "Основни", bg: "Може ли да платя с карта?", en: "Can I pay by card?", phonetic: "Mozhe li da platya s karta?"),
        .init(id: 3, group: "Основни", bg: "Говорите ли английски?", en: "Do you speak English?", phonetic: "Govorite li angliyski?"),
        .init(id: 4, group: "Транспорт", bg: "Има ли безстепенен достъп?", en: "Is there step-free access?", phonetic: "Ima li bezstepenen dostap?"),
        .init(id: 5, group: "Транспорт", bg: "Къде е автобусната спирка?", en: "Where is the bus stop?", phonetic: "Kade e avtobusnata spirka?"),
        .init(id: 6, group: "Транспорт", bg: "За центъра на Бургас ли е този автобус?", en: "Does this bus go to Burgas center?", phonetic: "Za tsentara na Burgas li e tozi avtobus?"),
        .init(id: 7, group: "Здраве", bg: "Търся аптека.", en: "I am looking for a pharmacy.", phonetic: "Tarsya apteka."),
        .init(id: 8, group: "Здраве", bg: "Имам нужда от помощ.", en: "I need help.", phonetic: "Imam nuzhda ot pomosht."),
        .init(id: 9, group: "Здраве", bg: "Къде е най-близката денонощна аптека?", en: "Where is the nearest 24/7 pharmacy?", phonetic: "Kade e nay-blizkata denonoshtna apteka?")
    ]
    private var visiblePhrases: [PhraseItem] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return phrases.filter { item in
            (selectedGroup == nil || item.group == selectedGroup) &&
            (term.isEmpty || "\(item.bg) \(item.en) \(item.phonetic)".localizedCaseInsensitiveContains(term))
        }
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Label("ОФЛАЙН РАЗГОВОРНИК", systemImage: "character.bubble.fill")
                        .font(.caption.bold()).tracking(1).foregroundStyle(EventTheme.ink)
                    Text("Полезни думи, подръка.").font(.title2.bold())
                    Text("Работи и без интернет. Покажи фразата или натисни иконата за произношение.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, alignment: .leading).padding(18).appCard()
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass").foregroundStyle(EventTheme.ink)
                    TextField("Търси фраза на BG или EN…", text: $query).autocorrectionDisabled()
                    if !query.isEmpty {
                        Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                    }
                }.padding(12).appCard(cornerRadius: 16)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        phraseGroupChip(title: "Всички", active: selectedGroup == nil) { selectedGroup = nil }
                        ForEach(groups, id: \.self) { group in
                            phraseGroupChip(title: group, active: selectedGroup == group) {
                                selectedGroup = selectedGroup == group ? nil : group
                            }
                        }
                    }
                }
                ForEach(visiblePhrases) { item in
                    let isSpeaking = speakingIndex == item.id
                    HStack(alignment: .top, spacing: 14) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 6) {
                                Text("BG").font(.caption2.bold()).foregroundStyle(.white)
                                    .padding(.horizontal, 6).padding(.vertical, 2)
                                    .background(EventTheme.accent, in: Capsule())
                                Text(item.group).font(.caption2.weight(.semibold)).foregroundStyle(EventTheme.ink)
                                    .padding(.horizontal, 7).padding(.vertical, 2)
                                    .background(EventTheme.ink.opacity(0.10), in: Capsule())
                                Text(item.phonetic).font(.caption).foregroundStyle(.secondary)
                            }
                            Text(item.bg).font(.title3.bold())
                            Text(item.en).font(.subheadline).foregroundStyle(.secondary)
                        }.frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled)
                        Button {
                            speak(item.bg, index: item.id)
                        } label: {
                            Image(systemName: isSpeaking ? "speaker.wave.3.fill" : "speaker.wave.2.fill")
                                .font(.subheadline.bold())
                                .foregroundStyle(isSpeaking ? .white : EventTheme.ink)
                                .symbolEffect(.variableColor.iterative, isActive: isSpeaking && !reduceMotion)
                                .frame(width: 44, height: 44)
                                .background(
                                    isSpeaking ? AnyShapeStyle(EventTheme.accent.gradient) : AnyShapeStyle(EventTheme.ink.opacity(0.10)),
                                    in: Circle()
                                )
                                .shadow(color: isSpeaking ? EventTheme.accent.opacity(0.32) : .clear, radius: 6, y: 2)
                        }
                        .buttonStyle(CardPressButtonStyle(scale: 0.92))
                        .accessibilityLabel(isSpeaking ? "Спри произношението: \(item.bg)" : "Произнеси: \(item.bg)")
                    }
                    .padding(18)
                    .appCard()
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(isSpeaking ? EventTheme.accent.opacity(0.45) : Color.clear, lineWidth: 1.5)
                            .allowsHitTesting(false)
                    )
                    .scaleEffect(isSpeaking && !reduceMotion ? 1.01 : 1.0)
                    .animation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.78), value: isSpeaking)
                }
            }.padding(16)
        }
        .background(Theme.background)
        .navigationTitle("BG / EN · Разговорник")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear {
            speechResetTask?.cancel()
            synthesizer.stopSpeaking(at: .immediate)
            speakingIndex = nil
        }
    }
    private func phraseGroupChip(title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.78)) {
                action()
            }
        } label: {
            Text(title)
                .font(.caption.bold())
                .padding(.horizontal, 13).frame(minHeight: 38)
                .foregroundStyle(active ? .white : EventTheme.ink)
                .background(active ? AnyShapeStyle(EventTheme.accent.gradient) : AnyShapeStyle(EventTheme.ink.opacity(0.08)), in: Capsule())
        }
        .buttonStyle(CardPressButtonStyle(scale: 0.95))
        .accessibilityAddTraits(active ? .isSelected : [])
    }
    private func speak(_ text: String, index: Int) {
        speechResetTask?.cancel()
        if speakingIndex == index && synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
            withAnimation(reduceMotion ? nil : .spring(response: 0.26, dampingFraction: 0.8)) {
                speakingIndex = nil
            }
            return
        }
        synthesizer.stopSpeaking(at: .immediate)
        withAnimation(reduceMotion ? nil : .spring(response: 0.26, dampingFraction: 0.8)) {
            speakingIndex = index
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "bg-BG")
        utterance.rate = 0.46
        synthesizer.speak(utterance)
        speechResetTask = Task {
            do { try await Task.sleep(for: .milliseconds(2200)) } catch { return }
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.8)) {
                if speakingIndex == index { speakingIndex = nil }
            }
        }
    }
}

struct ContributionMilestones: View {
    let places: Int
    let reviews: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Твоят принос").font(.headline)
            milestone("Откривател", symbol: "mappin.and.ellipse", count: places, target: 1, detail: "Първо добавено място")
            milestone("Градски гид", symbol: "map.fill", count: places, target: 5, detail: "5 добавени места")
            milestone("Полезен глас", symbol: "star.bubble.fill", count: reviews, target: 5, detail: "5 ревюта на тоалетни")
            Text("Лични постижения според наличните ти приноси. Не са класация или проверка на качеството.")
                .font(.caption).foregroundStyle(.secondary)
        }.padding(.vertical, 8)
    }
    private func milestone(_ title: String, symbol: String, count: Int, target: Int, detail: String) -> some View {
        let achieved = count >= target
        return HStack(spacing: 12) {
            Image(systemName: symbol).font(.title3.weight(.semibold))
                .foregroundStyle(achieved ? .white : .secondary)
                .symbolEffect(.bounce, value: achieved)
                .frame(width: 44, height: 44)
                .background(
                    achieved ? AnyShapeStyle(EventTheme.accent.gradient) : AnyShapeStyle(EventTheme.ink.opacity(0.06)),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                )
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(title).font(.subheadline.bold())
                    Spacer()
                    if achieved {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundStyle(EventTheme.ink)
                            .symbolEffect(.bounce, value: achieved)
                            .accessibilityLabel("Постигнато")
                    } else {
                        Text("\(count)/\(target)")
                            .font(.caption.bold().monospacedDigit())
                            .contentTransition(.numericText())
                            .foregroundStyle(.secondary)
                    }
                }
                Text(detail).font(.caption).foregroundStyle(.secondary)
                ProgressView(value: Double(min(count, target)), total: Double(target))
                    .tint(achieved ? EventTheme.mint : EventTheme.ink)
                    .animation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.8), value: count)
            }
        }.padding(.vertical, 4)
    }
}

struct ReportInboxView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("admin.resolvedReports.v1") private var resolvedRaw = ""
    @State private var selected: Toilet?
    @State private var selectedCategory: ReportCategory?
    @State private var statusFilter: StatusFilter = .all
    private enum StatusFilter: String, CaseIterable, Identifiable {
        case all = "Всички"
        case open = "Активни"
        case reviewed = "Прегледани"
        var id: String { rawValue }
    }
    private var resolvedIDs: Set<String> {
        Set(resolvedRaw.split(separator: ",").map(String.init))
    }
    private func isReviewed(_ report: IssueReport) -> Bool {
        resolvedIDs.contains(report.id.uuidString)
    }
    private func toggleReviewed(_ report: IssueReport) {
        var current = resolvedIDs
        let key = report.id.uuidString
        if current.contains(key) { current.remove(key) } else { current.insert(key) }
        resolvedRaw = current.sorted().joined(separator: ",")
    }
    private var visibleReports: [IssueReport] {
        store.data.reports.filter { report in
            (selectedCategory == nil || report.category == selectedCategory) &&
            (statusFilter == .all || (statusFilter == .reviewed ? isReviewed(report) : !isReviewed(report)))
        }.sorted { $0.createdAt > $1.createdAt }
    }
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                Text("Отвори сигнала, прегледай мястото и коригирай данните от неговата страница.")
                    .font(.subheadline).foregroundStyle(.secondary)
                Picker("Статус", selection: $statusFilter) {
                    ForEach(StatusFilter.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }.pickerStyle(.segmented)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        reportFilterChip(title: "Всички типове", active: selectedCategory == nil) {
                            selectedCategory = nil
                        }
                        ForEach(ReportCategory.allCases) { cat in
                            reportFilterChip(title: cat.title, active: selectedCategory == cat) {
                                selectedCategory = selectedCategory == cat ? nil : cat
                            }
                        }
                    }
                }
                if visibleReports.isEmpty {
                    ContentUnavailableView("Няма сигнали", systemImage: "checkmark.bubble")
                }
                ForEach(visibleReports) { report in
                    let toilet = store.toilets.first { $0.id == report.toiletID }
                    let reviewed = isReviewed(report)
                    VStack(alignment: .leading, spacing: 10) {
                        Button { selected = toilet } label: {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack {
                                    Label(toilet?.name ?? "Недостъпно място", systemImage: reviewed ? "checkmark.circle.fill" : "flag.fill")
                                        .font(.headline)
                                        .foregroundStyle(reviewed ? Theme.teal : .primary)
                                    Spacer()
                                    Text(report.category.title)
                                        .font(.caption.bold()).foregroundStyle(EventTheme.ink)
                                        .padding(.horizontal, 10).padding(.vertical, 4)
                                        .background(EventTheme.ink.opacity(0.10), in: Capsule())
                                }
                                Text(report.message).font(.subheadline).foregroundStyle(.primary)
                                HStack {
                                    Text(report.createdAt.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption).foregroundStyle(.secondary)
                                    Spacer()
                                    if toilet != nil {
                                        Label("Прегледай мястото", systemImage: "arrow.up.right")
                                            .font(.caption.bold()).foregroundStyle(EventTheme.ink)
                                    }
                                }
                            }.frame(maxWidth: .infinity, alignment: .leading)
                        }.buttonStyle(.plain).disabled(toilet == nil)
                        Divider()
                        HStack {
                            Button {
                                withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.78)) {
                                    toggleReviewed(report)
                                }
                            } label: {
                                Label(reviewed ? "Прегледан сигнал" : "Отбележи като прегледан",
                                      systemImage: reviewed ? "checkmark.seal.fill" : "circle")
                                    .font(.caption.bold())
                                    .foregroundStyle(reviewed ? Theme.teal : EventTheme.ink)
                            }.buttonStyle(.plain)
                            Spacer()
                        }
                    }.padding(18).appCard()
                }
            }.padding(16)
        }.background(Theme.background).navigationTitle(store.isAdmin ? "Сигнали за преглед" : "Моите сигнали")
            .navigationBarTitleDisplayMode(.inline).refreshable { await store.refresh() }
            .sheet(item: $selected) { ToiletDetailView(toilet: $0) }
    }
    private func reportFilterChip(title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.78)) {
                action()
            }
        } label: {
            Text(title)
                .font(.caption.bold())
                .padding(.horizontal, 12).frame(minHeight: 36)
                .foregroundStyle(active ? .white : EventTheme.ink)
                .background(active ? AnyShapeStyle(EventTheme.accent.gradient) : AnyShapeStyle(EventTheme.ink.opacity(0.08)), in: Capsule())
        }.buttonStyle(CardPressButtonStyle(scale: 0.95))
    }
}
