import SwiftUI
import UserNotifications
import CoreLocation

struct PersonalProgrammeView: View {
    @EnvironmentObject private var guide: VisitGuideStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var editing: VisitPlan?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Label("ЛИЧНА ПРОГРАМА", systemImage: "sparkles")
                        .font(.caption.bold()).tracking(1.1).foregroundStyle(EventTheme.pink)
                    Text("Твоят ритъм.\nТвоята програма.").font(.system(.largeTitle, design: .rounded, weight: .bold)).foregroundStyle(.white)
                    Text("Добави шоу, среща или разходка. Това е личният ти план, а не официална програма. Часовете са за Бургас.")
                        .font(.subheadline).foregroundStyle(EventTheme.muted)
                }
                Button { editing = VisitPlan() } label: {
                    Label("Добави в програмата", systemImage: "calendar.badge.plus").frame(maxWidth: .infinity)
                }.buttonStyle(AppPrimaryButtonStyle(color: EventTheme.pink)).disabled(guide.plans.count >= 50)
                if !guide.plans.isEmpty {
                    ShareLink(item: guide.calendarICS, preview: SharePreview("Eurovision Burgas 2027 (.ics)")) {
                        Label("Експорт в Календар (.ics)", systemImage: "calendar.badge.clock")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .foregroundStyle(.white)
                            .background(EventTheme.violet.opacity(0.22), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(EventTheme.violet.opacity(0.38), lineWidth: 1))
                    }.buttonStyle(CardPressButtonStyle())
                }
                if guide.plans.isEmpty {
                    ContentUnavailableView("Вечерта започва оттук", systemImage: "calendar", description: Text("Запази първия си план и го виж на началната страница."))
                }
                TimelineView(.periodic(from: .now, by: 30)) { context in
                    let upcoming = VisitPlan.upcoming(guide.plans, at: context.date)
                    ForEach(upcoming) { plan in planRow(plan, now: context.date) }
                    let previous = guide.plans.filter { $0.endsAt <= context.date }.sorted { $0.startsAt > $1.startsAt }
                    if !previous.isEmpty {
                        DisclosureGroup("Минали планове · \(previous.count)") {
                            ForEach(previous) { plan in planRow(plan, now: context.date).padding(.top, 8) }
                        }.foregroundStyle(EventTheme.muted).padding(16).eventCard(accent: EventTheme.violet)
                    }
                }
                Text("До 50 плана, запазени само на този телефон. Напомнянията изискват разрешение от iOS.")
                    .font(.caption).foregroundStyle(EventTheme.muted)
            }.padding(20)
        }.eventPage("Моята програма")
            .sheet(item: $editing) { PlanEditor(plan: $0) }
    }
    private func planRow(_ plan: VisitPlan, now: Date) -> some View {
        let active = plan.startsAt <= now && plan.endsAt > now
        let conflicts = plan.conflicts(in: guide.plans)
        return Button { editing = plan } label: {
            HStack(alignment: .top, spacing: 15) {
                Image(systemName: active ? "waveform" : (!conflicts.isEmpty ? "exclamationmark.triangle.fill" : "calendar"))
                    .font(.title3.weight(.semibold)).foregroundStyle(.white)
                    .symbolEffect(.variableColor.iterative, isActive: active && !reduceMotion)
                    .frame(width: 44, height: 44)
                    .background((active ? EventTheme.mint : (!conflicts.isEmpty ? Color.orange : EventTheme.pink)).gradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                VStack(alignment: .leading, spacing: 6) {
                    Text(plan.title).font(.headline).foregroundStyle(.white)
                    Text(plan.startsAt.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened, timeZone: OpeningSchedule.calendar.timeZone)))
                        .font(.subheadline.weight(.medium)).foregroundStyle(EventTheme.violet)
                    if !plan.venue.isEmpty { Label(plan.venue, systemImage: "mappin.and.ellipse").font(.caption).foregroundStyle(EventTheme.muted) }
                    if !conflicts.isEmpty {
                        Label("Застъпва се с „\(conflicts[0].title)“\(conflicts.count > 1 ? " (+\(conflicts.count - 1))" : "")", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption.weight(.semibold)).foregroundStyle(.orange)
                            .padding(.horizontal, 9).padding(.vertical, 4)
                            .background(Color.orange.opacity(0.16), in: Capsule())
                    }
                    if plan.reminder {
                        Label("Напомняне 30 мин по-рано", systemImage: "bell.fill")
                            .font(.caption.weight(.semibold)).foregroundStyle(EventTheme.mint)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(EventTheme.muted).padding(.top, 4)
            }.padding(18).eventCard(accent: active ? EventTheme.mint : (!conflicts.isEmpty ? Color.orange : EventTheme.pink))
        }.buttonStyle(CardPressButtonStyle()).contextMenu {
            Button("Изтрий плана", systemImage: "trash", role: .destructive) {
                PlanReminders.remove(plan)
                withAnimation(reduceMotion ? nil : .spring(response: 0.30, dampingFraction: 0.78)) {
                    guide.remove(plan)
                }
            }
        }
    }
}

struct NextPlanCard: View {
    @EnvironmentObject private var guide: VisitGuideStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            if let next = VisitPlan.upcoming(guide.plans, at: context.date).first {
                let conflicts = next.conflicts(in: guide.plans)
                NavigationLink { PersonalProgrammeView() } label: {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label(next.startsAt <= context.date ? "СЕГА В ТВОЯ ПЛАН" : "СЛЕДВА В ТВОЯ ПЛАН", systemImage: "waveform")
                                .font(.caption.bold()).tracking(0.8).foregroundStyle(EventTheme.mint)
                                .symbolEffect(.variableColor.iterative, isActive: !reduceMotion)
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(EventTheme.mint.opacity(0.14), in: Capsule())
                            if !conflicts.isEmpty {
                                Label("\(conflicts.count) застъпване", systemImage: "exclamationmark.triangle.fill")
                                    .font(.caption2.bold()).foregroundStyle(.orange)
                                    .padding(.horizontal, 8).padding(.vertical, 5)
                                    .background(Color.orange.opacity(0.16), in: Capsule())
                            }
                            Spacer()
                            Image(systemName: "arrow.up.right.circle.fill")
                                .font(.title3).foregroundStyle(EventTheme.mint)
                        }
                        Text(next.title).font(.title2.bold()).foregroundStyle(.white)
                        HStack(spacing: 12) {
                            if next.startsAt > context.date {
                                Label {
                                    Text(next.startsAt, style: .relative).monospacedDigit()
                                } icon: {
                                    Image(systemName: "clock.fill")
                                }
                                .font(.subheadline.bold()).foregroundStyle(EventTheme.pink)
                            } else {
                                Label("До \(next.endsAt.formatted(date: .omitted, time: .shortened))", systemImage: "play.fill")
                                    .font(.subheadline.bold()).foregroundStyle(EventTheme.pink)
                            }
                            if !next.venue.isEmpty {
                                Label(next.venue, systemImage: "mappin.and.ellipse")
                                    .font(.subheadline).foregroundStyle(EventTheme.muted).lineLimit(1)
                            }
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(20).eventCard(accent: EventTheme.mint)
                }.buttonStyle(CardPressButtonStyle())
            }
        }.environment(\.timeZone, OpeningSchedule.calendar.timeZone)
    }
}

final class GuideNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = GuideNotificationDelegate()
    static func install() { UNUserNotificationCenter.current().delegate = shared }
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}

private enum PlanReminders {
    static func remove(_ plan: VisitPlan) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [plan.notificationID])
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: [plan.notificationID])
    }
    static func schedule(_ plan: VisitPlan) async throws -> Bool {
        guard let date = plan.reminderDate(after: .now) else { remove(plan); return !plan.reminder }
        let center = UNUserNotificationCenter.current()
        guard try await center.requestAuthorization(options: [.alert, .sound]) else { return false }
        let content = UNMutableNotificationContent()
        content.title = plan.title
        content.body = "След 30 минути" + (plan.venue.isEmpty ? "" : " · " + plan.venue)
        content.sound = .default
        var components = OpeningSchedule.calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        components.timeZone = OpeningSchedule.calendar.timeZone
        try await center.add(UNNotificationRequest(identifier: plan.notificationID, content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)))
        return true
    }
}

private struct PlanEditor: View {
    @EnvironmentObject private var guide: VisitGuideStore
    @Environment(\.dismiss) private var dismiss
    @State var plan: VisitPlan
    @State private var saving = false
    @State private var message: String?
    var body: some View {
        NavigationStack {
            Form {
                Section("Личен план") {
                    TextField("Име на събитието или срещата", text: $plan.title)
                    TextField("Място / ориентир", text: $plan.venue)
                    DatePicker("Начало", selection: $plan.startsAt)
                    DatePicker("Край", selection: $plan.endsAt)
                }
                Section {
                    Toggle("Напомни 30 мин по-рано", isOn: $plan.reminder)
                    Text("Часова зона: Бургас. Ако началото е след по-малко от 30 минути, запази без напомняне.").font(.caption)
                }
                if guide.plans.contains(where: { $0.id == plan.id }) {
                    Button("Изтрий плана", role: .destructive) { PlanReminders.remove(plan); guide.remove(plan); dismiss() }.disabled(saving)
                }
                if let message { Text(message).foregroundStyle(.orange) }
                if saving { ProgressView("Запазване…") }
            }.environment(\.timeZone, OpeningSchedule.calendar.timeZone)
                .navigationTitle("Моят план").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Отказ") { dismiss() }.disabled(saving) }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Запази") { Task { await save() } }.disabled(!plan.isValid || saving)
                    }
                }.interactiveDismissDisabled(saving)
        }.tint(EventTheme.pink)
    }
    private func save() async {
        guard plan.isValid else { return }
        guard guide.plans.contains(where: { $0.id == plan.id }) || guide.plans.count < 50 else { message = "Достигнат е лимитът от 50 плана."; return }
        if plan.reminder && plan.reminderDate(after: .now) == nil {
            message = "За напомняне избери начало поне след 30 минути, или изключи напомнянето."; return
        }
        saving = true
        defer { saving = false }
        do {
            guard try await PlanReminders.schedule(plan) else {
                message = "Разреши известията от настройките на iPhone или изключи напомнянето и запази."; return
            }
            guard guide.save(plan) else { message = "Достигнат е лимитът от 50 плана."; return }
            dismiss()
        } catch { message = "Напомнянето не е запазено. Опитай отново или го изключи." }
    }
}

struct PersonalPreparationView: View {
    @EnvironmentObject private var guide: VisitGuideStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var title = ""
    private var completedCount: Int { guide.checklist.filter(\.completed).count }
    private var totalCount: Int { max(1, guide.checklist.count) }
    private var allCompleted: Bool { !guide.checklist.isEmpty && completedCount == guide.checklist.count }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("ПОДГОТОВКА", systemImage: "checklist")
                            .font(.caption.bold()).tracking(1.1).foregroundStyle(EventTheme.mint)
                        Spacer()
                        Text("\(Int((Double(completedCount) / Double(totalCount) * 100).rounded()))%")
                            .font(.subheadline.bold()).monospacedDigit()
                            .contentTransition(.numericText())
                            .foregroundStyle(EventTheme.mint)
                            .padding(.horizontal, 10).padding(.vertical, 4)
                            .background(EventTheme.mint.opacity(0.14), in: Capsule())
                    }
                    Text("Готов за вечерта.").font(.system(.largeTitle, design: .rounded, weight: .bold)).foregroundStyle(.white)
                    Text("\(completedCount) от \(guide.checklist.count) задачи отметнати")
                        .foregroundStyle(EventTheme.muted).font(.subheadline)
                        .contentTransition(.numericText())
                    ProgressView(value: Double(completedCount), total: Double(totalCount))
                        .tint(EventTheme.mint)
                        .animation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.80), value: completedCount)
                    if allCompleted {
                        Label("Всичко е готово за шоуто!", systemImage: "sparkles")
                            .font(.caption.bold())
                            .foregroundStyle(EventTheme.mint)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(EventTheme.mint.opacity(0.14), in: Capsule())
                            .transition(.scale(scale: 0.92).combined(with: .opacity))
                    }
                }.padding(20).eventCard(accent: EventTheme.mint)
                ForEach(guide.checklist) { item in
                    HStack(spacing: 12) {
                        Button {
                            withAnimation(reduceMotion ? nil : .spring(response: 0.30, dampingFraction: 0.76)) {
                                guide.toggle(item)
                            }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: item.completed ? "checkmark.circle.fill" : "circle")
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(item.completed ? EventTheme.mint : EventTheme.violet)
                                    .symbolEffect(.bounce, value: item.completed)
                                Text(item.title)
                                    .font(.headline)
                                    .strikethrough(item.completed, color: EventTheme.muted)
                                    .foregroundStyle(item.completed ? EventTheme.muted : .white)
                                Spacer(minLength: 0)
                            }.padding(.vertical, 12)
                        }.buttonStyle(.plain).accessibilityValue(item.completed ? "Готово" : "Предстои")
                        Button {
                            withAnimation(reduceMotion ? nil : .spring(response: 0.30, dampingFraction: 0.78)) {
                                guide.remove(item)
                            }
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .font(.title3)
                                .frame(width: 44, height: 44)
                        }
                            .accessibilityLabel("Премахни \(item.title)").foregroundStyle(EventTheme.muted.opacity(0.75))
                    }
                    .padding(.horizontal, 16)
                    .eventCard(accent: item.completed ? EventTheme.mint : EventTheme.violet)
                    .transition(.asymmetric(
                        insertion: .move(edge: .top).combined(with: .opacity),
                        removal: .scale(scale: 0.94).combined(with: .opacity)
                    ))
                }
                HStack(spacing: 10) {
                    TextField("Добави нещо свое…", text: $title)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14).padding(.vertical, 12)
                        .background(EventTheme.background.opacity(0.65), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(EventTheme.violet.opacity(0.28), lineWidth: 1))
                        .onSubmit(add)
                    Button(action: add) {
                        Image(systemName: "plus.circle.fill").font(.title).foregroundStyle(EventTheme.pink).frame(width: 44, height: 44)
                    }
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || guide.checklist.count >= 50)
                        .accessibilityLabel("Добави в списъка")
                }.padding(12).eventCard(accent: EventTheme.pink)
                ShareLink(item: guide.checklistSummary) {
                    Label("Сподели списъка", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                }.buttonStyle(AppPrimaryButtonStyle(color: EventTheme.accent))
                Text("Списъкът и личната програма остават на този телефон.").font(.caption).foregroundStyle(EventTheme.muted)
            }.padding(20)
        }.eventPage("Преди шоуто")
    }
    private func add() {
        withAnimation(reduceMotion ? nil : .spring(response: 0.32, dampingFraction: 0.78)) {
            guide.addChecklistItem(title)
            title = ""
        }
    }
}

struct WalkingDistanceBadge: View {
    @EnvironmentObject private var location: LocationService
    let coordinate: CLLocationCoordinate2D
    var body: some View {
        if let metres = WalkingEstimate.distance(from: location.location, to: coordinate) {
            let distance = metres < 1000 ? "\(Int(metres.rounded())) м" : String(format: "%.1f км", metres / 1000)
            if let minutes = WalkingEstimate.minutes(metres: metres) {
                Label("≈ \(minutes) мин · \(distance) по права линия", systemImage: "figure.walk")
                    .font(.caption.weight(.medium)).foregroundStyle(.secondary)
                    .accessibilityHint("Ориентир по права линия. Реалният маршрут може да е по-дълъг.")
            } else { Label("\(distance) по права линия", systemImage: "location").font(.caption.weight(.medium)).foregroundStyle(.secondary) }
        }
    }
}
