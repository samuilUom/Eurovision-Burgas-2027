import SwiftUI
import SafariServices

struct TransitStatusView: View {
    @ObservedObject var transit: BurgasTransitStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showPortal = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 14) {
                        Image(systemName: "bus.fill")
                            .font(.title2.weight(.semibold))
                            .foregroundStyle(.white)
                            .symbolEffect(.variableColor.iterative, isActive: !transit.vehicles.isEmpty && !reduceMotion)
                            .frame(width: 52, height: 52)
                            .background(EventCategory.transport.color.gradient, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                            .shadow(color: EventCategory.transport.color.opacity(0.28), radius: 7, y: 3)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("С автобус из Бургас").font(.title2.bold())
                            Text(transit.vehicles.isEmpty ? "Официални спирки и разписания" : "\(transit.vehicles.count) активни автобуса на живо")
                                .font(.subheadline).foregroundStyle(EventCategory.transport.ink)
                                .contentTransition(.numericText())
                        }
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label("\(transit.stops.count) официални спирки", systemImage: "mappin.and.ellipse")
                                .font(.headline)
                                .contentTransition(.numericText())
                            Spacer()
                            if let lastUpdated = transit.lastUpdated {
                                Label(lastUpdated.formatted(date: .omitted, time: .shortened), systemImage: "clock.arrow.circlepath")
                                    .font(.caption.bold())
                                    .foregroundStyle(EventCategory.transport.ink)
                                    .padding(.horizontal, 9).padding(.vertical, 4)
                                    .background(EventCategory.transport.ink.opacity(0.10), in: Capsule())
                            }
                        }
                        Text(transit.status).font(.subheadline).foregroundStyle(.secondary)
                        if transit.loading { ProgressView("Проверка на данните…") }
                        Text("Автобус се показва на картата само при GPS позиция от последните 2 минути. Спирките от Apple Maps и общността са обозначени отделно в подробностите.")
                            .font(.caption).foregroundStyle(.secondary)
                    }.padding(20).appCard()
                    Button { showPortal = true } label: {
                        Label("Отвори портала на Бургасбус", systemImage: "globe").frame(maxWidth: .infinity)
                    }.buttonStyle(CategoryButtonStyle(category: .transport))
                    Text("Маршрути, разписания и информация от превозвача.").font(.caption).foregroundStyle(.secondary)
                    ForEach(transit.vehicles) { bus in
                        HStack(spacing: 14) {
                            Image(systemName: "bus.fill")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(width: 42, height: 42)
                                .background(EventCategory.transport.color.gradient, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                            VStack(alignment: .leading, spacing: 5) {
                                Text(bus.title).font(.headline)
                                if !bus.label.isEmpty { Text(bus.label).font(.subheadline).foregroundStyle(.secondary) }
                                Text("GPS: \(Date(timeIntervalSince1970: bus.observed_at).formatted(date: .omitted, time: .standard))")
                                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
                            }
                            Spacer()
                        }.frame(maxWidth: .infinity, alignment: .leading).padding(16).appCard()
                    }
                }.padding(20)
            }.background(Theme.background).navigationTitle("Бургасбус").navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Готово") { dismiss() } } }
                .sheet(isPresented: $showPortal) { BurgasTransportPortal().ignoresSafeArea() }
        }.tint(EventCategory.transport.ink)
    }
}

private struct BurgasTransportPortal: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: URL(string: "https://transport.burgasbus.info/app/planner")!)
    }
    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
