# Eurovision Burgas 2027 — Section-by-Section Development Plan (`ROADMAP.md`)

This roadmap defines the section-by-section upgrades across **Frontend (Antigravity — Track B)** and **Backend / Data / Logic (ChatGPT Pro / Codex — Track A)**. Both agents must follow [AGENTS.md](AGENTS.md) and update [HANDOFF.md](HANDOFF.md) after every turn.

---

## Section 1: Launch & Event Hub (`Събитие` Tab)
- **Files:** `FindMyToiletApp.swift`, `EventHomeView.swift`, `VisitGuide.swift`, `VisitGuideViews.swift`
- **Done So Far (Antigravity):** Concert-stage animated launch screen (3 soundwave rings, dual rotating spotlights, starlight particles, 2 counter-rotating satellites with comet tail, 11-bar equalizer), staggered bento grid, live waveform badges, and 100%-complete checklist celebration.
- **Next Backend Upgrade (ChatGPT Pro — Track A):**
  - Add `.ics` calendar export / deep-link import support and conflict detection (overlapping time slots) in `VisitPlan` (`VisitGuide.swift`).
  - Add a curated, offline-ready **Burgas Quick Facts / Emergency & Transport Cheat-Sheet** model in `VisitGuide.swift`.
- **Next Frontend Upgrade (Antigravity — Track B):**
  - Add a timeline conflict warning badge on overlapping plans in `PersonalProgrammeView.swift`, a 1-tap **"Export to Apple Calendar / Share Plan"** button, and a collapsible **"Насоки за посетители"** quick-card on `EventLandingView.swift`.

---

## Section 2: Interactive City Map & Discovery (`Карта` Tab)
- **Files:** `EventHomeView.swift`, `CityMapView.swift`, `CityPlaces.swift`, `BurgasTransit.swift`, `DiscoverView.swift`
- **Done So Far (Codex + Antigravity):** Marker clustering, zoom-on-tap, overlapping-places sheet, satellite mode toggle, walking time estimates (`≈ X мин`), animated Карта/Списък switch, and category chips.
- **Next Backend Upgrade (ChatGPT Pro — Track A):**
  - Add **Smart Multi-Filter Logic** in `CityPlaceCatalogue` / `Toilet` (`Open Now`, `24/7 Only`, `Wheelchair Accessible`, `Free Only`, `Card Payment`) with fast in-memory filtering and unit tests.
  - Add **Last-Updated Freshness & Offline Cache Timestamp** tracking for `BurgasTransitStore` and `CityPlacesSearch`.
- **Next Frontend Upgrade (Antigravity — Track B):**
  - Build a horizontal **Quick Filter Pill Bar** (`Отворени сега`, `Достъпни ♿️`, `Безплатни`, `24/7`) with animated active counters and a **"Няма резултати · Изчисти филтрите"** empty-state card.
  - Upgrade the `TransitStatusView` sheet and cluster selection sheet with richer route badges and smooth spring transitions.

---

## Section 3: Place Details, Reviews & Category Features (`Тоалетни`, `Хапване` & City Categories)
- **Files:** `ToiletDetailView.swift`, `RestaurantDetailView.swift`, `PlaceFeatures.swift`, `PlaceFeatureViews.swift`, `Models.swift`, `RestaurantCommunity.swift`, `Backend/*.sql`
- **Done So Far (Codex + Antigravity):** Structured `PlaceFeatures` metadata for all categories, closing-soon orange alert banner, animated tab sections, and gradient feature cards.
- **Next Backend Upgrade (ChatGPT Pro — Track A):**
  - **Helpful Review Upvotes (`Полезно`):** Add `Backend/review-upvotes.sql` migration + idempotent upvote toggle in `CloudClient.swift`, `Models.swift`, `RestaurantCommunity.swift`, and `AppStore.swift`.
  - **Structured Quick-Tags for Reviews:** Allow toilet & restaurant reviews to include verified quick-tags (e.g., `Чисто`, `Бързо обслужване`, `Има сапун`).
- **Next Frontend Upgrade (Antigravity — Track B):**
  - Add an animated **„Полезно 👍 (X)“** upvote button on every toilet and restaurant review card (`ToiletDetailView.swift`, `RestaurantDetailView.swift`).
  - Add an interactive full-screen **Photo Lightbox / Zoom Carousel** when tapping review photos.

---

## Section 4: Walking Navigation (`RouteView`)
- **Files:** `RouteView.swift`, `Models.swift`
- **Done So Far:** Live GPS walking polyline, step-by-step instructions, and auto-recalculation on movement.
- **Next Backend Upgrade (ChatGPT Pro — Track A):**
  - **Multi-Stop Pit-Stop Routing:** Extend `WalkingRoute` in `RouteView.swift` to support an optional intermediate stopover (`origin -> stopover -> destination`), computing total distance, combined walking minutes, and merged steps + unit tests.
- **Next Frontend Upgrade (Antigravity — Track B):**
  - Add a **„+ Добави спирка по пътя (Банкомат / Тоалетна / Магазин)“** pill in `RouteView.swift`, dual-color route polylines (Leg 1 vs Leg 2), and an interactive step progress card.

---

## Section 5: Favorites Organizer (`Любими` Tab)
- **Files:** `FavoriteOrganizerView.swift`, `CityFavorites.swift`, `VisitGuide.swift`
- **Done So Far:** Custom collections, private notes per user/server, proximity/name sorting, combined map, and sharing.
- **Next Backend Upgrade (ChatGPT Pro — Track A):**
  - **Custom Itinerary Ordering & Export:** Add optional manual ordering or "Walk My Collection" nearest-neighbor sorting helper in `VisitGuide.swift` so a user can turn a Favorite Collection into an ordered walking tour.
- **Next Frontend Upgrade (Antigravity — Track B):**
  - Add quick collection filter pills (in addition to the folder menu) in `FavoriteOrganizerView.swift` and a **„Направи маршрут през колекцията“** action button.

---

## Section 6: Profile, Admin Moderation & More (`Профил` & `Още` Tabs)
- **Files:** `ProfileView.swift`, `MoreView.swift`, `PlaceFeatureViews.swift`, `VisitGuide.swift`, `Backend/*.sql`
- **Done So Far:** Contributor milestones with progress bars, Admin issue-report inbox navigation, and offline BG/EN phrasebook with live `AVSpeechSynthesizer` Bulgarian voice playback.
- **Next Backend Upgrade (ChatGPT Pro — Track A):**
  - **Bilingual App Language Engine (`BG / EN`):** Add `AppLanguage` (`bg` / `en`) in `VisitGuide.swift` with localized strings for tabs, categories, filters, and statuses while keeping Burgas place names intact.
  - **Admin Report Resolution State:** Add `status` (`open` / `resolved`) support for issue reports in `Models.swift`, `CloudClient.swift`, and `Backend/`.
- **Next Frontend Upgrade (Antigravity — Track B):**
  - Add a 1-tap **BG / EN** segmented switcher in `MoreView.swift` and `EventLandingView.swift`.
  - Add a **„Нови / Архив“** filter segmented control and **"Маркирай като решен"** button in `ReportInboxView` (`PlaceFeatureViews.swift`) for admins, plus a search bar and category pills in `VisitorHelpView` (`BG / EN · Разговорник`).
