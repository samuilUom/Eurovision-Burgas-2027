import SwiftUI

@main
struct FindMyToiletApp: App {
    @StateObject private var store = AppStore()
    @StateObject private var location = LocationService()
    @StateObject private var guide = VisitGuideStore()
    init() { GuideNotificationDelegate.install() }
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(location)
                .environmentObject(guide)
                .onChange(of: store.transitScope + (store.userID ?? ""), initial: true) { _, _ in
                    guide.activateMemos(server: store.transitScope, userID: store.userID)
                }
                .tint(Theme.teal)
        }
    }
}

enum Theme {
    static let teal = Color(red: 0.04, green: 0.48, blue: 0.43)
    static let background = Color(uiColor: .systemGroupedBackground)
    static let surface = Color(uiColor: .secondarySystemGroupedBackground)
    static let border = Color.primary.opacity(0.07)
    static let softTeal = teal.opacity(0.09)
}

private struct AppCardModifier: ViewModifier {
    let cornerRadius: CGFloat
    func body(content: Content) -> some View {
        content
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.primary.opacity(0.10), Color.primary.opacity(0.04)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                ).allowsHitTesting(false))
            .shadow(color: .black.opacity(0.045), radius: 10, x: 0, y: 4)
    }
}

extension View {
    func appCard(cornerRadius: CGFloat = 22) -> some View {
        modifier(AppCardModifier(cornerRadius: cornerRadius))
    }
}

struct AppPrimaryButtonStyle: ButtonStyle {
    var color: Color = Theme.teal
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .padding(.horizontal, 18).padding(.vertical, 12)
            .frame(minHeight: 48)
            .foregroundStyle(.white)
            .background(color.gradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.white.opacity(0.18), lineWidth: 1))
            .shadow(color: color.opacity(isEnabled ? 0.28 : 0), radius: 8, y: 4)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(isEnabled ? (configuration.isPressed ? 0.88 : 1) : 0.45)
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

struct AppSecondaryButtonStyle: ButtonStyle {
    var color: Color = Theme.teal
    var ink: Color? = nil
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14).padding(.vertical, 10)
            .frame(minHeight: 44)
            .foregroundStyle(configuration.role == .destructive ? Color.red : (ink ?? color))
            .background(configuration.role == .destructive ? Color.red.opacity(0.09) : (ink ?? color).opacity(0.10),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder((configuration.role == .destructive ? Color.red : (ink ?? color)).opacity(0.16), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(isEnabled ? (configuration.isPressed ? 0.72 : 1) : 0.45)
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

private enum AppTab: Int, CaseIterable, Identifiable {
    case event, map, favorites, profile, more
    var id: Int { rawValue }
    var title: String { title(in: .bg) }
    func title(in language: AppLanguage) -> String {
        switch self {
        case .event: return language.text(.event)
        case .map: return language.text(.map)
        case .favorites: return language.text(.favorites)
        case .profile: return language.text(.profile)
        case .more: return language.text(.more)
        }
    }
    var symbol: String {
        switch self {
        case .event: return "sparkles"
        case .map: return "map"
        case .favorites: return "heart"
        case .profile: return "person.crop.circle"
        case .more: return "square.grid.2x2"
        }
    }
    var selectedSymbol: String { self == .event ? symbol : symbol + ".fill" }
}

struct RootView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedTab: AppTab = .event
    @State private var showingLaunch = true
    @State private var mapOpened = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selectedCategory: EventCategory = .toilets
    var body: some View {
        ZStack {
            mainTabs.accessibilityHidden(showingLaunch).allowsHitTesting(!showingLaunch)
            if showingLaunch {
                AppLoadingView()
                    .transition(reduceMotion ? .opacity : .asymmetric(
                        insertion: .opacity,
                        removal: .opacity.combined(with: .scale(scale: 1.04))
                    ))
                    .zIndex(1)
            }
        }
        .preferredColorScheme(selectedTab == .event || showingLaunch ? .dark : nil)
        .task { await store.start() }
        .task {
            // Showcase the animated Eurovision stage launch briefly while local & cloud data warm up.
            do { try await Task.sleep(for: .milliseconds(reduceMotion ? 750 : 1350)) } catch { return }
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.42)) { showingLaunch = false }
        }
    }
    private var mainTabs: some View {
        TabView(selection: $selectedTab) {
            EventLandingView(openMap: { value in selectedCategory = value; selectedTab = .map },
                             openFavorites: { selectedTab = .favorites })
                .toolbar(.hidden, for: .tabBar).tag(AppTab.event).tabItem { Label("Събитие", systemImage: "sparkles") }
            Group {
                if mapOpened || selectedTab == .map {
                    EventHomeView(category: $selectedCategory, isActive: selectedTab == .map)
                } else { Color.clear }
            }
                .toolbar(.hidden, for: .tabBar).tag(AppTab.map).tabItem { Label("Карта", systemImage: "map") }
            FavoritesView().toolbar(.hidden, for: .tabBar).tag(AppTab.favorites).tabItem { Label("Любими", systemImage: "heart") }
            ProfileView().toolbar(.hidden, for: .tabBar).tag(AppTab.profile).tabItem { Label("Профил", systemImage: "person.crop.circle") }
            MoreView().toolbar(.hidden, for: .tabBar).tag(AppTab.more).tabItem { Label("Още", systemImage: "ellipsis.circle") }
        }
        .tint(selectedTab == .map ? selectedCategory.ink : EventTheme.ink)
        .toolbar(.hidden, for: .tabBar)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            EventTabBar(selection: $selectedTab, category: selectedCategory, favoritesCount: store.totalFavoriteCount)
                .environment(\.colorScheme, selectedTab == .event ? .dark : colorScheme)
                .background(selectedTab == .event ? EventTheme.background : Theme.background)
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if let message = store.errorMessage {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                    Text(message).font(.caption).lineLimit(4)
                    Spacer(minLength: 0)
                    Button { store.errorMessage = nil } label: {
                        Image(systemName: "xmark").font(.caption.bold()).frame(width: 44, height: 44)
                    }
                        .accessibilityLabel("Скрий съобщението")
                }
                .padding(.leading, 16).padding(.trailing, 4).padding(.vertical, 8)
                .appCard(cornerRadius: 16).padding(.horizontal, 12).padding(.vertical, 6)
            }
        }
        .task(id: "\(scenePhase)-\(selectedTab)") {
            guard scenePhase == .active, selectedTab != .profile else { return }
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(30)) } catch { return }
                if selectedTab != .profile { await store.refresh(quiet: true) }
            }
        }
        .onChange(of: selectedTab) { _, tab in
            if tab == .map { mapOpened = true }
            if tab != .profile { Task { await store.refresh(quiet: true) } }
        }
        .onChange(of: scenePhase) { _, phase in if phase == .active && selectedTab != .profile { Task { await store.refresh(quiet: true) } } }
    }
}

private struct EventTabBar: View {
    @Binding var selection: AppTab
    let category: EventCategory
    let favoritesCount: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(AppLanguage.storageKey) private var languageCode = AppLanguage.bg.rawValue
    private var language: AppLanguage { AppLanguage(preference: languageCode) }
    @Namespace private var tabNamespace
    private var accent: Color { selection == .map ? category.ink : selection == .event ? EventTheme.pink : EventTheme.ink }
    var body: some View {
        HStack(alignment: .top, spacing: 2) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    withAnimation(reduceMotion ? nil : .spring(response: 0.30, dampingFraction: 0.76)) {
                        selection = tab
                    }
                } label: {
                    VStack(spacing: 4) {
                        ZStack(alignment: .topTrailing) {
                            ZStack {
                                if selection == tab {
                                    Capsule()
                                        .fill(accent.opacity(0.16))
                                        .overlay(Capsule().strokeBorder(accent.opacity(0.30), lineWidth: 1))
                                        .matchedGeometryEffect(id: "activeTabPill", in: tabNamespace)
                                }
                                Image(systemName: selection == tab ? tab.selectedSymbol : tab.symbol)
                                    .font(.system(size: 20, weight: .semibold))
                                    .symbolEffect(.bounce, value: selection == tab)
                            }
                            .frame(width: 46, height: 32)
                            .scaleEffect(selection == tab ? 1.05 : 1.0)
                            if tab == .favorites && favoritesCount > 0 {
                                Text("\(min(favoritesCount, 99))")
                                    .font(.system(size: 10, weight: .bold)).monospacedDigit()
                                    .contentTransition(.numericText())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 5).padding(.vertical, 1.5)
                                    .background(EventTheme.pink, in: Capsule())
                                    .offset(x: 4, y: -3)
                                    .transition(.scale.combined(with: .opacity))
                            }
                        }.accessibilityHidden(true)
                        Text(tab.title(in: language)).font(.caption2.weight(selection == tab ? .bold : .medium))
                            .fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.center)
                    }.foregroundStyle(selection == tab ? accent : Color.secondary)
                        .frame(maxWidth: .infinity, minHeight: 56).padding(.vertical, 4).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityLabel(tab.title(in: language))
                    .accessibilityValue(tab == .favorites ? "\(favoritesCount) запазени места" : "")
                    .accessibilityAddTraits(selection == tab ? .isSelected : [])
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.30, dampingFraction: 0.78), value: favoritesCount)
        .padding(7).background(.regularMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Color.white.opacity(0.18), Theme.border],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: .black.opacity(0.10), radius: 14, y: 5)
            .padding(.horizontal, 12).padding(.top, 6).padding(.bottom, 4)
    }
}

struct DemoNotice: View {
    var body: some View {
        Label("Демо • Обектите и условията са примерни", systemImage: "info.circle")
            .font(.caption).foregroundStyle(.secondary)
    }
}

struct StoreError: ViewModifier {
    @EnvironmentObject private var store: AppStore
    func body(content: Content) -> some View {
        content.alert("Неуспешно действие", isPresented: Binding(
            get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } }
        )) {
            Button("Разбрах", role: .cancel) { store.errorMessage = nil }
        } message: { Text(store.errorMessage ?? "") }
    }
}
extension View { func storeError() -> some View { modifier(StoreError()) } }

extension PlaceAvailability {
    var color: Color {
        switch self {
        case .open: return Theme.teal
        case .openingSoon: return EventTheme.adaptive(0x99520A, dark: 0xFFC078)
        case .closed, .unknown: return .secondary
        }
    }
}

struct AvailabilityBadge: View {
    let availability: PlaceAvailability
    var body: some View {
        Label(availability.title, systemImage: availability.symbol)
            .font(.caption.weight(.semibold)).foregroundStyle(availability.color)
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background(availability.color.opacity(0.10), in: Capsule())
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct StatusLabel: View {
    let toilet: Toilet
    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            AvailabilityBadge(availability: toilet.availability(at: context.date))
        }
    }
}

struct ToiletCard: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var location: LocationService
    let toilet: Toilet
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "toilet.fill")
                    .font(.title3.weight(.semibold)).foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(Theme.teal.gradient, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .shadow(color: Theme.teal.opacity(0.24), radius: 6, y: 3)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 5) {
                    Text(toilet.name).font(.headline).foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(toilet.address).font(.subheadline).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary).padding(.top, 6).accessibilityHidden(true)
            }
            if toilet.isDemo {
                Label("Демо • непроверено място", systemImage: "info.circle")
                    .font(.caption).foregroundStyle(.orange)
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { status; cost; Spacer(minLength: 0); ratingSummary }
                VStack(alignment: .leading, spacing: 8) { status; cost; ratingSummary }
            }
            if let distance = toilet.distance(from: location.location) {
                WalkingDistanceBadge(coordinate: toilet.coordinate)
                    .accessibilityLabel(distance < 1000 ? "\(Int(distance)) м по права линия" : String(format: "%.1f км по права линия", distance / 1000))
            }
            if !toilet.amenities.isEmpty {
                amenityBadges
            }
        }
        .padding(16).appCard()
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
    private var amenityBadges: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 135), alignment: .leading)], alignment: .leading, spacing: 8) {
            ForEach(toilet.amenities) { amenity in
                Label(amenity == .wheelchair ? "Достъпност" : amenity == .changingTable ? "Повиване" : "Вода",
                      systemImage: amenity.symbol)
                    .font(.caption.weight(.semibold)).foregroundStyle(Theme.teal)
                    .padding(.horizontal, 10).padding(.vertical, 7)
                    .background(Theme.softTeal, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .accessibilityLabel(amenity.title)
            }
        }
    }
    @ViewBuilder private var ratingSummary: some View {
        if let score = store.rating(for: toilet.id) {
            Label(String(format: "%.1f · %d", score, store.reviews(for: toilet.id).count), systemImage: "star.fill")
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.teal)
                .padding(.horizontal, 9).padding(.vertical, 5)
                .background(Theme.softTeal, in: Capsule())
                .accessibilityLabel(String(format: "%.1f от 5, %d ревюта", score, store.reviews(for: toilet.id).count))
        } else { Text("Без оценки").font(.caption).foregroundStyle(.secondary) }
    }
    private var status: some View {
        StatusLabel(toilet: toilet)
    }
    private var cost: some View {
        Text(toilet.priceText)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 9).padding(.vertical, 5)
            .background(Color.primary.opacity(0.05), in: Capsule())
    }
}


private struct AppLoadingView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    var body: some View {
        SharedLaunchScreen(animating: !reduceMotion && scenePhase == .active)
            .ignoresSafeArea()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Eurovision Burgas 2027. Откриваме ритъма на града…")
    }
}

// Use the actual system launch layout after startup too, avoiding two drifting copies.
private struct SharedLaunchScreen: UIViewControllerRepresentable {
    let animating: Bool
    final class Coordinator {
        let aura = LoadingStageAuraView()
        let orbit = LoadingOrbitView()
        let equalizer = LoadingEqualizerView()
    }
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIViewController(context: Context) -> UIViewController {
        let controller = UIStoryboard(name: "LaunchScreenEurovision", bundle: .main).instantiateInitialViewController()!
        controller.loadViewIfNeeded()
        let aura = context.coordinator.aura
        aura.translatesAutoresizingMaskIntoConstraints = false
        if let orbitImage = controller.view.viewWithTag(110) {
            controller.view.insertSubview(aura, belowSubview: orbitImage)
        } else {
            controller.view.addSubview(aura)
        }
        NSLayoutConstraint.activate([
            aura.widthAnchor.constraint(equalToConstant: 320),
            aura.heightAnchor.constraint(equalToConstant: 320),
            aura.centerXAnchor.constraint(equalTo: controller.view.centerXAnchor),
            aura.centerYAnchor.constraint(equalTo: controller.view.centerYAnchor)
        ])
        let orbit = context.coordinator.orbit
        orbit.translatesAutoresizingMaskIntoConstraints = false
        controller.view.addSubview(orbit)
        NSLayoutConstraint.activate([
            orbit.widthAnchor.constraint(equalToConstant: 268),
            orbit.heightAnchor.constraint(equalToConstant: 268),
            orbit.centerXAnchor.constraint(equalTo: controller.view.centerXAnchor),
            orbit.centerYAnchor.constraint(equalTo: controller.view.centerYAnchor)
        ])
        let equalizer = context.coordinator.equalizer
        equalizer.translatesAutoresizingMaskIntoConstraints = false
        controller.view.addSubview(equalizer)
        NSLayoutConstraint.activate([
            equalizer.widthAnchor.constraint(equalToConstant: 144),
            equalizer.heightAnchor.constraint(equalToConstant: 36),
            equalizer.centerXAnchor.constraint(equalTo: controller.view.centerXAnchor),
            equalizer.centerYAnchor.constraint(equalTo: controller.view.centerYAnchor, constant: 267)
        ])
        return controller
    }
    func updateUIViewController(_ controller: UIViewController, context: Context) {
        // The static launch glyph and moving glyph share the same top-of-orbit position.
        (controller.view.viewWithTag(110) as? UIImageView)?.image = UIImage(named: animating ? "EventLaunchRing" : "EventLaunchOrbit")
        controller.view.viewWithTag(111)?.isHidden = animating
        context.coordinator.aura.isHidden = !animating
        context.coordinator.aura.setAnimating(animating)
        context.coordinator.orbit.isHidden = !animating
        context.coordinator.orbit.setAnimating(animating)
        controller.view.viewWithTag(114)?.isHidden = animating
        context.coordinator.equalizer.isHidden = !animating
        context.coordinator.equalizer.setAnimating(animating)
        if let logo = controller.view.viewWithTag(112)?.layer {
            logo.shadowColor = UIColor(red: 1.0, green: 0.39, blue: 0.69, alpha: 1).cgColor
            logo.shadowOffset = .zero
            logo.shadowRadius = 22
            logo.shadowOpacity = animating ? 0.65 : 0
            if animating && logo.animation(forKey: "breath") == nil {
                let pulse = CABasicAnimation(keyPath: "transform.scale")
                pulse.fromValue = 0.96; pulse.toValue = 1.07; pulse.duration = 1.35
                pulse.autoreverses = true; pulse.repeatCount = .infinity
                pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                logo.add(pulse, forKey: "breath")
            } else if !animating { logo.removeAnimation(forKey: "breath") }
        }
    }
    static func dismantleUIViewController(_ controller: UIViewController, coordinator: Coordinator) {
        coordinator.aura.setAnimating(false)
        coordinator.orbit.setAnimating(false)
        coordinator.equalizer.setAnimating(false)
        controller.view.viewWithTag(112)?.layer.removeAnimation(forKey: "breath")
    }
}

// Expanding stage soundwave rings, rotating spotlight beams, and twinkling starlight behind the Eurovision emblem.
private final class LoadingStageAuraView: UIView {
    private var rings: [CAShapeLayer] = []
    private var stars: [CALayer] = []
    private let glow = CALayer()
    private let beamRotor = CALayer()
    private let beam1 = CAShapeLayer()
    private let beam2 = CAShapeLayer()
    private let colors: [UIColor] = [
        UIColor(red: 1.0, green: 0.39, blue: 0.69, alpha: 0.48),
        UIColor(red: 0.67, green: 0.55, blue: 1.0, alpha: 0.40),
        UIColor(red: 0.37, green: 0.90, blue: 0.75, alpha: 0.34)
    ]
    private let starOffsets: [(dx: CGFloat, dy: CGFloat, size: CGFloat)] = [
        (-118, -88, 6), (124, -76, 5), (-132, 54, 5),
        (116, 92, 6), (-48, -138, 4.5), (62, 134, 4.5)
    ]

    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        isAccessibilityElement = false

        glow.backgroundColor = UIColor(red: 0.43, green: 0.24, blue: 0.79, alpha: 0.26).cgColor
        layer.addSublayer(glow)

        beam1.fillColor = UIColor(red: 1.0, green: 0.39, blue: 0.69, alpha: 0.08).cgColor
        beam2.fillColor = UIColor(red: 0.37, green: 0.90, blue: 0.75, alpha: 0.07).cgColor
        beamRotor.addSublayer(beam1)
        beamRotor.addSublayer(beam2)
        layer.addSublayer(beamRotor)

        for color in colors {
            let ring = CAShapeLayer()
            ring.fillColor = UIColor.clear.cgColor
            ring.strokeColor = color.cgColor
            ring.lineWidth = 2.2
            layer.addSublayer(ring)
            rings.append(ring)
        }

        for (index, item) in starOffsets.enumerated() {
            let star = CALayer()
            let color = colors[index % colors.count].withAlphaComponent(0.9)
            star.backgroundColor = color.cgColor
            star.cornerRadius = item.size / 2
            star.shadowColor = color.cgColor
            star.shadowRadius = 6
            star.shadowOpacity = 0.85
            star.shadowOffset = .zero
            layer.addSublayer(star)
            stars.append(star)
        }
    }
    required init?(coder: NSCoder) { fatalError("Use init()") }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        glow.bounds = CGRect(x: 0, y: 0, width: 176, height: 176)
        glow.position = center
        glow.cornerRadius = 88

        beamRotor.bounds = bounds
        beamRotor.position = center
        let beamPath1 = UIBezierPath()
        beamPath1.move(to: center)
        beamPath1.addArc(withCenter: center, radius: 156, startAngle: -.pi * 0.18, endAngle: .pi * 0.18, clockwise: true)
        beamPath1.close()
        beamPath1.move(to: center)
        beamPath1.addArc(withCenter: center, radius: 156, startAngle: .pi * 0.82, endAngle: .pi * 1.18, clockwise: true)
        beamPath1.close()
        beam1.frame = bounds
        beam1.path = beamPath1.cgPath

        let beamPath2 = UIBezierPath()
        beamPath2.move(to: center)
        beamPath2.addArc(withCenter: center, radius: 148, startAngle: .pi * 0.34, endAngle: .pi * 0.66, clockwise: true)
        beamPath2.close()
        beamPath2.move(to: center)
        beamPath2.addArc(withCenter: center, radius: 148, startAngle: -.pi * 0.66, endAngle: -.pi * 0.34, clockwise: true)
        beamPath2.close()
        beam2.frame = bounds
        beam2.path = beamPath2.cgPath

        let baseRect = CGRect(x: 0, y: 0, width: 148, height: 148)
        let path = UIBezierPath(ovalIn: baseRect).cgPath
        for ring in rings {
            ring.bounds = baseRect
            ring.position = center
            ring.path = path
        }
        for (index, star) in stars.enumerated() {
            let offset = starOffsets[index]
            star.bounds = CGRect(x: 0, y: 0, width: offset.size, height: offset.size)
            star.position = CGPoint(x: center.x + offset.dx, y: center.y + offset.dy)
        }
        CATransaction.commit()
    }

    func setAnimating(_ enabled: Bool) {
        guard enabled else {
            glow.removeAllAnimations()
            beamRotor.removeAllAnimations()
            rings.forEach { $0.removeAllAnimations() }
            stars.forEach { $0.removeAllAnimations() }
            return
        }
        guard rings.first?.animation(forKey: "ripple") == nil else { return }
        let start = CACurrentMediaTime()

        let glowPulse = CABasicAnimation(keyPath: "transform.scale")
        glowPulse.fromValue = 0.90
        glowPulse.toValue = 1.16
        glowPulse.duration = 1.8
        glowPulse.autoreverses = true
        glowPulse.repeatCount = .infinity
        glowPulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        glow.add(glowPulse, forKey: "glowPulse")

        let beamSpin = CABasicAnimation(keyPath: "transform.rotation.z")
        beamSpin.fromValue = 0
        beamSpin.toValue = 2 * Double.pi
        beamSpin.duration = 14.0
        beamSpin.repeatCount = .infinity
        beamSpin.timingFunction = CAMediaTimingFunction(name: .linear)
        beamRotor.add(beamSpin, forKey: "beamSpin")

        for (index, ring) in rings.enumerated() {
            let scale = CABasicAnimation(keyPath: "transform.scale")
            scale.fromValue = 0.84
            scale.toValue = 2.12
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 0.88
            fade.toValue = 0.0
            let group = CAAnimationGroup()
            group.animations = [scale, fade]
            group.duration = 2.5
            group.beginTime = start + Double(index) * 0.82
            group.repeatCount = .infinity
            group.timingFunction = CAMediaTimingFunction(name: .easeOut)
            ring.add(group, forKey: "ripple")
        }

        for (index, star) in stars.enumerated() {
            let twinkle = CABasicAnimation(keyPath: "opacity")
            twinkle.fromValue = 0.20
            twinkle.toValue = 1.0
            let pop = CABasicAnimation(keyPath: "transform.scale")
            pop.fromValue = 0.65
            pop.toValue = 1.45
            let group = CAAnimationGroup()
            group.animations = [twinkle, pop]
            group.duration = 0.9 + Double(index % 3) * 0.25
            group.beginTime = start + Double(index) * 0.18
            group.autoreverses = true
            group.repeatCount = .infinity
            group.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            star.add(group, forKey: "twinkle")
        }
    }
}

// Core Animation interpolates the dual-satellite orbit and 3-dot comet tail without rebuilding SwiftUI on every frame.
private final class LoadingOrbitView: UIView {
    private let orbit = CALayer()
    private let badge = CALayer()
    private let glyph = CALayer()
    private let trailDot1 = CALayer()
    private let trailDot2 = CALayer()
    private let trailDot3 = CALayer()
    private let innerOrbit = CALayer()
    private let innerBadge = CALayer()
    private let innerGlyph = CALayer()

    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        layer.addSublayer(innerOrbit)
        layer.addSublayer(orbit)

        orbit.addSublayer(trailDot3)
        orbit.addSublayer(trailDot2)
        orbit.addSublayer(trailDot1)
        orbit.addSublayer(badge)
        badge.addSublayer(glyph)

        badge.backgroundColor = UIColor(red: 0.43, green: 0.24, blue: 0.79, alpha: 1).cgColor
        badge.borderColor = UIColor(red: 1.0, green: 0.39, blue: 0.69, alpha: 0.72).cgColor
        badge.borderWidth = 1.5
        badge.cornerRadius = 24
        badge.shadowColor = UIColor(red: 1.0, green: 0.39, blue: 0.69, alpha: 1).cgColor
        badge.shadowRadius = 12
        badge.shadowOpacity = 0.68
        badge.shadowOffset = .zero

        trailDot1.backgroundColor = UIColor(red: 1.0, green: 0.39, blue: 0.69, alpha: 0.82).cgColor
        trailDot1.cornerRadius = 4.5
        trailDot2.backgroundColor = UIColor(red: 0.37, green: 0.90, blue: 0.75, alpha: 0.70).cgColor
        trailDot2.cornerRadius = 3.5
        trailDot3.backgroundColor = UIColor(red: 0.37, green: 0.73, blue: 1.0, alpha: 0.55).cgColor
        trailDot3.cornerRadius = 2.5

        let config = UIImage.SymbolConfiguration(pointSize: 22, weight: .semibold)
        glyph.contents = UIImage(systemName: "music.note", withConfiguration: config)?
            .withTintColor(.white, renderingMode: .alwaysOriginal).cgImage
        glyph.contentsGravity = .resizeAspect

        innerOrbit.addSublayer(innerBadge)
        innerBadge.addSublayer(innerGlyph)
        innerBadge.backgroundColor = UIColor(red: 1.0, green: 0.39, blue: 0.69, alpha: 0.92).cgColor
        innerBadge.cornerRadius = 15
        innerBadge.shadowColor = UIColor(red: 1.0, green: 0.39, blue: 0.69, alpha: 1).cgColor
        innerBadge.shadowRadius = 9
        innerBadge.shadowOpacity = 0.55
        innerBadge.shadowOffset = .zero
        let sparkConfig = UIImage.SymbolConfiguration(pointSize: 14, weight: .bold)
        innerGlyph.contents = UIImage(systemName: "sparkles", withConfiguration: sparkConfig)?
            .withTintColor(.white, renderingMode: .alwaysOriginal).cgImage
        innerGlyph.contentsGravity = .resizeAspect
    }
    required init?(coder: NSCoder) { fatalError("Use init()") }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        orbit.bounds = bounds
        orbit.position = center
        badge.bounds = CGRect(x: 0, y: 0, width: 48, height: 48)
        badge.position = CGPoint(x: bounds.midX, y: bounds.midY - 110)
        glyph.frame = CGRect(x: 12, y: 10, width: 24, height: 28)
        let scale = window?.screen.scale ?? traitCollection.displayScale
        glyph.contentsScale = scale

        trailDot1.bounds = CGRect(x: 0, y: 0, width: 9, height: 9)
        trailDot1.position = CGPoint(x: bounds.midX - 42, y: bounds.midY - 101)
        trailDot2.bounds = CGRect(x: 0, y: 0, width: 7, height: 7)
        trailDot2.position = CGPoint(x: bounds.midX - 78, y: bounds.midY - 78)
        trailDot3.bounds = CGRect(x: 0, y: 0, width: 5, height: 5)
        trailDot3.position = CGPoint(x: bounds.midX - 101, y: bounds.midY - 42)

        innerOrbit.bounds = bounds
        innerOrbit.position = center
        innerBadge.bounds = CGRect(x: 0, y: 0, width: 30, height: 30)
        innerBadge.position = CGPoint(x: bounds.midX, y: bounds.midY + 86)
        innerGlyph.frame = CGRect(x: 7, y: 7, width: 16, height: 16)
        innerGlyph.contentsScale = scale
        CATransaction.commit()
    }

    func setAnimating(_ enabled: Bool) {
        guard enabled else {
            orbit.removeAllAnimations()
            badge.removeAllAnimations()
            innerOrbit.removeAllAnimations()
            innerBadge.removeAllAnimations()
            return
        }
        guard orbit.animation(forKey: "orbit") == nil else { return }
        let start = CACurrentMediaTime()
        for (target, turns, duration, key) in [
            (orbit, 1.0, 4.4, "orbit"),
            (badge, -1.0, 4.4, "upright"),
            (innerOrbit, -1.0, 5.8, "innerOrbit"),
            (innerBadge, 1.0, 5.8, "innerUpright")
        ] {
            let animation = CABasicAnimation(keyPath: "transform.rotation.z")
            animation.fromValue = 0
            animation.toValue = turns * 2 * Double.pi
            animation.duration = duration
            animation.repeatCount = .infinity
            animation.timingFunction = CAMediaTimingFunction(name: .linear)
            animation.beginTime = start
            target.add(animation, forKey: key)
        }
        for (target, duration) in [(badge, 0.95), (innerBadge, 1.15)] {
            let pulse = CABasicAnimation(keyPath: "transform.scale")
            pulse.fromValue = 0.93
            pulse.toValue = 1.08
            pulse.duration = duration
            pulse.autoreverses = true
            pulse.repeatCount = .infinity
            pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            target.add(pulse, forKey: "satellitePulse")
        }
    }
}


// Lightweight 11-bar stage equalizer wave off SwiftUI's view-update path.
private final class LoadingEqualizerView: UIView {
    private let heights: [CGFloat] = [8, 13, 19, 25, 18, 32, 18, 25, 19, 13, 8]
    private var bars: [CALayer] = []
    private let palette: [UIColor] = [
        UIColor(red: 0.37, green: 0.73, blue: 1.0, alpha: 1),
        UIColor(red: 0.52, green: 0.64, blue: 1.0, alpha: 1),
        UIColor(red: 0.67, green: 0.55, blue: 1.0, alpha: 1),
        UIColor(red: 1.0, green: 0.39, blue: 0.69, alpha: 1),
        UIColor(red: 0.37, green: 0.90, blue: 0.75, alpha: 1),
        UIColor(red: 1.0, green: 0.39, blue: 0.69, alpha: 1),
        UIColor(red: 0.37, green: 0.90, blue: 0.75, alpha: 1),
        UIColor(red: 1.0, green: 0.39, blue: 0.69, alpha: 1),
        UIColor(red: 0.67, green: 0.55, blue: 1.0, alpha: 1),
        UIColor(red: 0.52, green: 0.64, blue: 1.0, alpha: 1),
        UIColor(red: 0.37, green: 0.73, blue: 1.0, alpha: 1)
    ]
    init() {
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        for index in 0..<heights.count {
            let bar = CALayer()
            bar.backgroundColor = palette[index].cgColor
            bar.cornerRadius = 3
            bar.shadowColor = palette[index].cgColor
            bar.shadowRadius = 4.5
            bar.shadowOpacity = 0.5
            bar.shadowOffset = .zero
            layer.addSublayer(bar); bars.append(bar)
        }
    }
    required init?(coder: NSCoder) { fatalError("Use init()") }
    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin(); CATransaction.setDisableActions(true)
        for (index, bar) in bars.enumerated() {
            bar.bounds = CGRect(x: 0, y: 0, width: 6, height: heights[index])
            bar.position = CGPoint(x: CGFloat(index) * 13 + 7, y: 18)
        }
        CATransaction.commit()
    }
    func setAnimating(_ enabled: Bool) {
        let start = CACurrentMediaTime()
        for (index, bar) in bars.enumerated() {
            guard enabled else { bar.removeAllAnimations(); continue }
            guard bar.animation(forKey: "music") == nil else { continue }
            let animation = CAKeyframeAnimation(keyPath: "transform.scale.y")
            animation.values = index.isMultiple(of: 2)
                ? [0.38, 1.38, 0.62, 1.18, 0.38]
                : [0.52, 1.15, 0.36, 1.32, 0.52]
            animation.keyTimes = [0, 0.25, 0.5, 0.75, 1.0]
            animation.duration = 0.92 + Double(index % 4) * 0.14
            animation.beginTime = start + Double(index) * 0.055
            animation.repeatCount = .infinity
            animation.calculationMode = .cubic
            bar.add(animation, forKey: "music")
        }
    }
}
