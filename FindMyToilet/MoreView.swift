import SwiftUI

struct MoreView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("guide.map.satellite") private var satellite = false
    @AppStorage(AppLanguage.storageKey) private var languageCode = AppLanguage.bg.rawValue
    private var language: AppLanguage { AppLanguage(preference: languageCode) }
    @State private var logoGlow = false
    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.9.0"
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .center, spacing: 16) {
                        Image("EventLaunchLogo").resizable().scaledToFit()
                            .frame(width: 68, height: 68)
                            .scaleEffect(logoGlow && !reduceMotion ? 1.04 : 0.98)
                            .shadow(color: EventTheme.pink.opacity(logoGlow ? 0.55 : 0.32), radius: logoGlow ? 14 : 9)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 5) {
                            Text("EUROVISION · 2027")
                                .font(.caption2.bold()).tracking(1.1).foregroundStyle(EventTheme.pink)
                            Text("Eurovision Burgas 2027").font(.title3.bold()).foregroundStyle(.white)
                            Text("Независим градски гид · v\(version)").font(.subheadline).foregroundStyle(EventTheme.muted)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(20)
                        .background(
                            LinearGradient(
                                colors: [EventTheme.surface, EventTheme.background],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .strokeBorder(EventTheme.violet.opacity(0.32), lineWidth: 1)
                        )
                        .shadow(color: EventTheme.accent.opacity(0.18), radius: 12, y: 5)
                    HStack(spacing: 14) {
                        Image(systemName: "globe")
                            .font(.title3.weight(.semibold)).foregroundStyle(.white)
                            .symbolEffect(.bounce, value: language)
                            .frame(width: 44, height: 44)
                            .background(EventTheme.pink.gradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(language == .bg ? "Език на интерфейса" : "Interface language").font(.headline)
                            Text(language == .bg ? "Български / English за навигация и филтри" : "Bulgarian / English for navigation & filters")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 8)
                        HStack(spacing: 4) {
                            ForEach(AppLanguage.allCases) { option in
                                Button {
                                    withAnimation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.78)) {
                                        languageCode = option.rawValue
                                    }
                                } label: {
                                    Text(option.rawValue.uppercased())
                                        .font(.caption.bold())
                                        .padding(.horizontal, 10).padding(.vertical, 7)
                                        .foregroundStyle(language == option ? .white : EventTheme.ink)
                                        .background(language == option ? AnyShapeStyle(EventTheme.pink.gradient) : AnyShapeStyle( Color.clear), in: Capsule())
                                }.buttonStyle(.plain)
                                    .accessibilityAddTraits(language == option ? .isSelected : [])
                            }
                        }
                        .padding(4)
                        .background(EventTheme.ink.opacity(0.10), in: Capsule())
                    }.padding(18).appCard()
                    NavigationLink { VisitorHelpView() } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "character.bubble.fill")
                                .font(.title3.weight(.semibold)).foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(EventTheme.accent.gradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            VStack(alignment: .leading, spacing: 4) {
                                Text("BG / EN · Разговорник").font(.headline).foregroundStyle(.primary)
                                Text("Полезни фрази и гласово произношение офлайн").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.secondary)
                        }.padding(18).appCard()
                    }.buttonStyle(CardPressButtonStyle())
                    Toggle(isOn: $satellite) {
                        HStack(spacing: 14) {
                            Image(systemName: "globe.europe.africa.fill")
                                .font(.title3.weight(.semibold)).foregroundStyle(.white)
                                .symbolEffect(.bounce, value: satellite)
                                .frame(width: 44, height: 44)
                                .background(Theme.teal.gradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Сателитна основна карта").font(.headline)
                                Text("Хибриден изглед с имена на улици").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }.padding(18).appCard()
                    VStack(alignment: .leading, spacing: 12) {
                        Label(store.configured ? "Свързани с общността" : "Демонстрация", systemImage: store.configured ? "person.2.fill" : "info.circle")
                            .font(.headline).foregroundStyle(EventTheme.ink)
                        Text(store.configured ? "Тоалетните, ревютата и снимките се споделят между потребителите. В другите категории можеш да добавяш места чрез + и да разглеждаш резултати от Apple Maps. „Супермаркети и магазини“ има филтър „Нонстоп“, според подателя или името. Статусът на официалните спирки и живите GPS позиции е в панела „Бургасбус“ на картата." : "Тоалетните са примерни. Свържете общата база от „Профил“, за да добавяте тоалетни и ревюта. Другите категории използват Apple Maps.")
                            .font(.subheadline).foregroundStyle(.secondary)
                        if !store.configured { DemoNotice() }
                    }.padding(18).appCard()
                    VStack(alignment: .leading, spacing: 16) {
                        Label("Поверителност и маршрути", systemImage: "hand.raised.fill")
                            .font(.headline).foregroundStyle(EventTheme.ink)
                        information("Твоите данни", symbol: "person.crop.circle", text: "Публичното име, добавените места, ревютата и снимките са видими за другите. Любимите са лични; сигналите се виждат от автора и администраторите.")
                        Divider()
                        information("Защитен вход", symbol: "lock.shield", text: "Паролата не се пази на телефона. Сесията за вход се съхранява защитено в Keychain.")
                        Divider()
                        information("Местоположение", symbol: "location", text: "Позицията се използва за близки места. Търсенето и видимата област на картата се изпращат към Apple Maps; заявеният маршрут използва и началната Ви позиция. Те не се записват в нашата база.")
                        Divider()
                        information("По пътя", symbol: "figure.walk", text: "Маршрутите остават в приложението и изискват интернет. При придвижване се обновяват автоматично; можете да натиснете и „Обнови“. Няма гласови инструкции.")
                    }.padding(18).appCard()
                    HStack {
                        Label(store.isAdmin ? "Сигнали от потребителите" : "Моите сигнали", systemImage: "flag")
                            .font(.headline)
                        Spacer()
                        NavigationLink { ReportInboxView() } label: {
                            Label("Филтрирай (\(store.data.reports.count))", systemImage: "line.3.horizontal.decrease.circle")
                                .font(.caption.bold())
                                .foregroundStyle(EventTheme.ink)
                        }
                    }.padding(.horizontal, 4)
                    if store.data.reports.isEmpty {
                        VStack(spacing: 10) {
                            Image(systemName: "checkmark.bubble").font(.title).foregroundStyle(EventTheme.ink)
                            Text("Няма сигнали").font(.headline)
                            Text("При неточна информация можеш да изпратиш сигнал от страницата на мястото.")
                                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        }.frame(maxWidth: .infinity).padding(24).appCard()
                    }
                    ForEach(store.data.reports.sorted { $0.createdAt > $1.createdAt }) { report in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(store.toilets.first { $0.id == report.toiletID }?.name ?? report.toiletID).font(.headline)
                            Text(report.category.title).font(.caption.weight(.semibold)).foregroundStyle(EventTheme.ink)
                                .padding(.horizontal, 10).padding(.vertical, 6).background(EventTheme.ink.opacity(0.09), in: Capsule())
                            Text(report.message).font(.subheadline)
                            Text(report.createdAt.formatted(date: .abbreviated, time: .shortened)).font(.caption).foregroundStyle(.secondary)
                        }.frame(maxWidth: .infinity, alignment: .leading).padding(18).appCard()
                    }
                }.padding(16)
            }
            .background(Theme.background)
            .refreshable { await store.refresh() }
            .navigationTitle(language.text(.more))
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 2.1).repeatForever(autoreverses: true)) {
                    logoGlow = true
                }
            }
        }
    }
    private func information(_ title: String, symbol: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol).foregroundStyle(EventTheme.ink)
                .frame(width: 32, height: 32).background(EventTheme.ink.opacity(0.09), in: RoundedRectangle(cornerRadius: 10))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(text).font(.subheadline).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
