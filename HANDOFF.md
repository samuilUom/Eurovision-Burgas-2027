# Agent Handoff Log (`HANDOFF.md`)

Both **Antigravity** and **ChatGPT Pro (Codex)** read and update this file to stay synchronized without manual copy-pasting. See [AGENTS.md](AGENTS.md) for the ownership split and verification rules.

---

## Current Project State
- **Active Xcode Project:** `Eurovision Burgas 2027.xcodeproj` (scheme: `Eurovision Burgas 2027` / `FindMyToilet`)
- **Latest Feature Wave Completed:** Merged Wave 1 ([FEATURES.md](FEATURES.md))
  - Personal event schedule + 30-min notifications & custom preparation checklist (`VisitGuide.swift`, `VisitGuideViews.swift`)
  - Map marker clustering, zoom-on-tap, overlapping place sheet, satellite mode toggle, and walking time/distance estimates (`CityMapView.swift`, `CityPlaces.swift`, `DiscoverView.swift`)
  - Favorites collections, private notes per user/server, proximity/name sorting, combined map, and sharing (`FavoriteOrganizerView.swift`, `CityFavorites.swift`)
  - Category-specific structured metadata & views for Restaurants, ATMs, Shops, Healthcare, Fuel, EV Charging, and Transport (`PlaceFeatures.swift`, `PlaceFeatureViews.swift`, `Backend/place-features.sql`)
  - Contributor milestones on Profile, Admin issue-report navigation, and offline BG/EN phrasebook (`ProfileView.swift`, `MoreView.swift`)

---

## Next Planned Tasks by Agent

### For ChatGPT Pro (Codex) — Track A (Backend, Models & Logic)
1. **Completed 2026-11-13 — Helpful Review Upvotes:** Additive SQL migration, model/client/store support and regression tests ready. User still needs to apply `Backend/review-helpful.sql`; Track B controls remain pending.
2. **Completed 2026-11-13 — One-Stop Walking Route Calculation:** Optional waypoint and atomic two-leg calculation ready. Track B stop selector and dual-leg rendering remain pending.
3. **Completed 2026-11-13 — BG/EN Helper:** Typed `AppLanguage` labels and category translations ready. Track B language switcher and replacing view labels remain pending.

### For Antigravity — Track B (UI/UX, SwiftUI Views & Verification)
1. **Completed 2026-11-13 — Verify & Audit Wave 1 + Track A:** Passed all 161/161 XCTests and 33-file iOS 17 Simulator typecheck.
2. **Completed 2026-11-13 — Concert-Stage Loading Screen & Global UI/Animation Polish:** Implemented `LoadingStageAuraView`, dual-satellite `LoadingOrbitView`, 11-bar `LoadingEqualizerView`, `CardPressButtonStyle`, and `@Namespace` `.matchedGeometryEffect` transitions.
3. **Completed 2026-11-13 — Hook Up UI for All 6 Track B Sections:** Connected Schedule Conflict Badges, `.ics` Calendar Export, Collapsible Burgas Visitor Quick-Card, Smart Quick-Filter Pill Bar + Freshness Timestamps, Helpful Review Upvotes + Sort + Zoomable Photo Lightbox, One-Stopover Route Picker + Dual-Leg Polylines, Favorites Collection Chips + Walking Tour Order, and 1-Tap BG/EN Switcher + Phrasebook & Admin Report Filters.

---

## Latest Handoff


### 2026-12-03 — Codex (GitHub checkpoint)

- Prepared all pending application, backend, tests, documentation and Xcode-project rename changes for the user-requested push to `samuilUom/Eurovision-Burgas-2027`, branch `main`.
- Preserved Antigravity's current UI/animation implementations without source edits. Added only this handoff entry during the publishing task.
- Re-ran the complete suite: **161/161 XCTests passed**, full iOS 17 Simulator source typecheck passed, and Info.plist, PrivacyInfo.xcprivacy and project.pbxproj validation passed. `git diff --check` passed.
- Reviewed changed/untracked paths: local build caches, signing material, user state and deployment configuration remain excluded by `.gitignore`. The secret-pattern match was a short invalid-key unit-test fixture, not a credential.
- No live Supabase migration or device installation performed. Backend migration activation and on-device checks remain separate steps.

### 2026-11-13 — Antigravity (Track B: All 6 Frontend & Animation Upgrades Connected to Track A)

- **Section 1 — `EventLandingView` & `PersonalProgrammeView` (`VisitGuideViews.swift`, `EventHomeView.swift`):**
  - Connected `plan.conflicts(in: guide.plans)` to display orange overlap warning badges on both `PersonalProgrammeView` plan cards and `NextPlanCard`.
  - Added a 1-tap `ShareLink` `.ics` calendar export button (`guide.calendarICS`) in `PersonalProgrammeView`.
  - Added a collapsible **Burgas Visitor Quick-Card ("Бързи насоки за Бургас")** on `EventLandingView` with 1-tap emergency `112` call, Burgasbus transit map jump, ATMs map jump, and offline BG/EN phrasebook navigation.
- **Section 2 — `EventHomeView` & `TransitStatusView` (`EventHomeView.swift`, `TransitStatusView.swift`):**
  - Connected `SmartPlaceFilters` (`openNow`, `freeOnly`, `wheelchairAccessible`, `nonstopOnly`) with an animated horizontal Quick-Filter Pill Bar and clear-filters chip.
  - Added `search.lastUpdated` and `transit.lastUpdated` freshness timestamps in the `EventHomeView` footer and upgraded `TransitStatusView` with animated live bus count badges and vehicle cards.
- **Section 3 — `ToiletDetailView` & `RestaurantDetailView` (`ToiletDetailView.swift`, `RestaurantDetailView.swift`):**
  - Connected idempotent **"Полезно 👍"** review upvote buttons (`store.loadReviewHelpful`, `store.setReviewHelpful`, `store.pendingHelpfulReviews`, `feed.applyHelpful`) with `.symbolEffect(.bounce)` and `.contentTransition(.numericText())`, respecting `store.helpfulScope`, guest/self-vote disabling, and `"Най-полезни"` sorting.
  - Added `ZoomablePhotoView` (pinch-to-zoom `MagnifyGesture` `1.0×...3.0×` + double-tap zoom + `1×` reset pill) to both `ReviewPhotoViewer` and `RestaurantPhotoPage`.
- **Section 4 — `RouteView` (`RouteView.swift`):**
  - Preserved `WalkingRoute` logic untouched at the top of `RouteView.swift`.
  - Added `StopoverPickerSheet` (**"+ Добави спирка по пътя"**), active stopover card with swap/remove buttons, dual-leg `MapPolyline` rendering (`walking.legs`), stopover `Marker`, and combined `walking.totalDistance`, `walking.totalExpectedTravelTime`, and `walking.steps`.
- **Section 5 — `FavoriteOrganizerView` (`FavoriteOrganizerView.swift`):**
  - Added horizontal collection filter chips with item count badges.
  - Connected `WalkingEstimate.collectionOrder(_:from:coordinate:)` to a **"Подреди като маршрут за разходка"** toggle that numbers favorite cards (`1`, `2`, `3`…) and draws a dashed walking-tour polyline across markers in `FavoriteCollectionMap`.
- **Section 6 — `FindMyToiletApp`, `MoreView` & `PlaceFeatureViews` (`FindMyToiletApp.swift`, `MoreView.swift`, `PlaceFeatureViews.swift`, `EventHomeView.swift`):**
  - Connected `@AppStorage(AppLanguage.storageKey)` (`AppLanguage`) to `EventTabBar`, `CategoryChip`, `EventHomeView`, `EventLandingView` (compact header `BG / EN` pill), and `MoreView` (1-tap `BG / EN` language switcher card).
  - Upgraded `VisitorHelpView` with search and category filter chips (`Основни`, `Транспорт`, `Здраве`), and upgraded `ReportInboxView` with status (`Всички`, `Активни`, `Прегледани`) and `ReportCategory` filter chips.
- **Verification:** Passed **161 / 161 XCTests** (`0` failures), full **33-file iOS 17 Simulator `swiftc -typecheck`** (`0` errors), and `plutil -lint` on `Info.plist`, `PrivacyInfo.xcprivacy`, and `project.pbxproj`.


### 2026-11-13 — Codex (Section-by-section Track A additions)

- Added `VisitPlan.conflicts(in:)`: excludes self/invalid plans; touching endpoints do not overlap; returns chronologically sorted conflicts.
- Added `VisitGuideStore.calendarICS` and `calendarICS(at:)`: exports valid upcoming/ongoing plans, stable event UIDs, UTC dates, CRLF, escaped text and UTF-8-safe 75-octet folding. Does not request Calendar access or upload personal plans. Track B can share the string as a `.ics` file.
- Added `SmartPlaceFilters(openNow:freeOnly:wheelchairAccessible:nonstopOnly:)` with overloaded `matches(_:at:)` for Toilet and CityPlace. All active predicates combine with AND; unknown evidence fails the requested predicate. Use `places.filter { filters.matches($0) }`. CityPlace gains optional typed `price` and `wheelchairAccessible` evidence; these are transient model fields, not a new persisted schema. Current importers leave them unknown until supplied with verified structured data; do not infer them from names or free-form notes.
- Added observable `lastUpdated: Date?` to CityPlacesSearch and BurgasTransitStore. Search restores the original cache timestamp, clears it with the visible snapshot, and advances it only when publishing fetched results. Transit records successful stops/live fetch time, preserves it on failure, clears on backend scope changes. This is fetch freshness, not GPS source freshness or a guarantee of current opening hours.
- Existing idempotent Helpful implementation remains authoritative: `setReviewHelpful(...helpful:scope:)` accepts desired state for safe retries, updates local toilet review state after cloud acknowledgement, and restaurant feeds accept receipts. Authentication is required; offline votes are not fabricated or queued. Added requested `Backend/review-upvotes.sql` as an identical, rerunnable compatibility entry point for `review-helpful.sql`; use either file. No live SQL applied.
- WalkingRoute now also accepts `calculate(from:destinations:stopover: Toilet?)`, exposes `stopover` and merged ordered `steps`. Existing `legs`, `totalDistance`, `totalExpectedTravelTime` and coordinate `via:` API remain. Stopover argument must be explicit on the overload to preserve old call sites. UI must render all legs and retain the chosen stop for recalculation.
- Added generic `WalkingEstimate.collectionOrder(_:from:coordinate:)`: greedy nearest-neighbor straight-line order, stable ties, invalid points excluded; invalid origin returns empty. This is an ordering heuristic, not a street-route optimizer. Track B passes the selected collection and its coordinates.
- Reused existing AppLanguage and added BG/EN filter labels `.openNow`, `.freeOnly`, `.wheelchairAccessible`, `.nonstopOnly`. Stored category values and Burgas place names remain intact.

**Files:** VisitGuide.swift, Models.swift, CityPlaces.swift, BurgasTransit.swift, RouteView.swift (WalkingRoute logic only), FindMyToiletTests.swift, Backend/review-upvotes.sql, HANDOFF.md. Existing CloudClient/AppStore/RestaurantCommunity upvote support was retained rather than duplicated.

**Verification:** 161/161 XCTest tests passed (8 additional section tests), full 33-file iOS 17 Simulator source typecheck passed, 41 local PostgreSQL Helpful checks passed, all three required plist/project validations passed, git diff whitespace check passed. Logs and full-suite harness remain `../../work/track-a-tests.log`, `../../work/track-a-typecheck.log`, `../../work/check-track-a.py`. All eight protected UI files verified unchanged. No live database changes, device install or visual testing performed. UI controls and verified city-price/accessibility data ingestion remain Track B/integration work. Broader roadmap items not in this request (calendar import, quick facts, review tags, report resolution) remain future tasks.

### 2026-11-13 — Codex (Track A: Helpful votes, one stopover, BG/EN helper)

**Ownership preserved:** Read `AGENTS.md`, `HANDOFF.md`, `ROADMAP.md` and inspected existing uncommitted changes before editing. All eight protected Antigravity UI/animation files are byte-for-byte unchanged from the start of this task. In the shared `RouteView.swift`, only `WalkingRoute` changed; the entire `RouteView` SwiftUI section is unchanged. Existing work was not reverted or committed.

**Files changed:**
- Added `Backend/review-helpful.sql`, `Backend/REVIEW-HELPFUL.md`, `Backend/tests/review-helpful.mjs`.
- Modified `FindMyToilet/Models.swift`, `RestaurantCommunity.swift`, `CloudClient.swift`, `AppStore.swift`, `RouteView.swift` (logic only), `VisitGuide.swift`, and `FindMyToiletTests/FindMyToiletTests.swift`.
- Updated this handoff last. No project-file changes or new Swift packages in the app.

**Helpful votes — UI integration contract:**
- `ReviewKind` is `.toilet` / `.restaurant`. `ReviewHelpfulStatus` has `reviewID`, `kind`, `count`, `voted`. Both review models expose optional `helpful` plus `helpfulCount` / `markedHelpful`. `nil` is unknown/unloaded, not a confirmed zero. Helpful state is excluded from review Codable payloads so an author cannot forge counts or poison review decoding.
- Capture `store.helpfulScope` when opening a review page. `loadReviewHelpful(kind:reviewIDs:scope:)` loads up to 100 IDs. `setReviewHelpful(kind:reviewID:helpful:scope:)` sends an explicit desired state, making retries idempotent. Toilet receipts update `data.reviews` automatically; apply returned restaurant receipts with `RestaurantFeed.applyHelpful(_:)` after checking the current page/scope.
- Disable the specific button using `pendingHelpfulReviews` and `AppStore.helpfulKey(kind:reviewID:)`. Require sign-in; disable self-voting. The backend enforces both, serializes writes and enforces one vote per user/review. Account/connection changes invalidate old results; an older read overlapping a vote returns no receipts. Do not manually increment counts or toggle again when retrying an uncertain response.
- Read failures must not hide reviews. The vote RPC is deliberately loaded separately from the existing restaurant snapshot. Reset/reload the restaurant feed's helpful state when `helpfulScope` changes. Handle missing migration as setup-required rather than a Wi-Fi error. Full details: `Backend/REVIEW-HELPFUL.md`.
- **Database activation pending:** User runs the whole `Backend/review-helpful.sql` in the existing Supabase project after the base/restaurant schema exists. Codex did not execute live SQL, modify Google reviews, or expose voter identities.

**Waypoint — UI integration contract:**
- `await walking.calculate(from: location, destinations: [target], via: stopCoordinate)` accepts one optional waypoint. Omitting `via` retains existing behavior; multiple destination candidates still select nearest to the origin. Invalid coordinates are rejected; an exact endpoint duplicate is collapsed to one leg.
- Render **all** `walking.legs` polylines and fit the map to their combined bounds. Use `totalDistance` and `totalExpectedTravelTime`; `route` remains the first leg only for backward compatibility. `waypoint` exposes the requested stop. Travel time excludes time spent at the stop.
- Both legs publish together only after success. A missing second leg leaves no partial trip. Reset, cancellation, parent-task cancellation, one overall timeout, and superseded-request guards cover both legs. Track B still needs the stop selector, route retry/recalculation passing the selected waypoint, and two-leg display.

**Language — UI integration contract:**
- Store `.bg` / `.en` raw values with `@AppStorage(AppLanguage.storageKey)` (`app.language.v1`). Resolve with `AppLanguage(preference:)`; unsupported/missing settings default to Bulgarian, and regional forms such as `en-US` are accepted.
- `language.text(.helpful)` and other typed `AppLanguage.Label` cases cover main navigation/actions/statuses. `language.categoryTitle(category, grouped: true)` combines healthcare labels; the legacy convenience category maps to shops. `displayName` and `locale` are available. This is a lightweight starting table, not a claim that the whole interface is already translated. Place names, reviews, user input, and stored category IDs remain unchanged.

**Verification:**
- **153/153 XCTest tests passed** (130 existing + 23 new), running the entire `FindMyToiletTests.swift` suite in a local macOS Swift package with actual app models/store/client and the extracted `WalkingRoute` logic. No live API calls. Harness: `../../work/check-track-a.py`; log: `../../work/track-a-tests.log`.
- Full **33-file iOS 17 Simulator Swift source typecheck passed**, zero errors. Log: `../../work/track-a-typecheck.log`.
- **41 isolated PostgreSQL/PGlite checks passed** using actual migrations, including rerun preservation, duplicate/unvote requests, self-vote/auth rejection, direct-table access denial, bounds, and deletion cascades. Script: `Backend/tests/review-helpful.mjs`. These sequential local checks do not substitute for a concurrent two-device staging test.
- `plutil -lint` passed for `Info.plist`, `PrivacyInfo.xcprivacy`, and `Eurovision Burgas 2027.xcodeproj/project.pbxproj`; `git diff --check` passed. Protected-file hashes and unchanged RouteView UI were verified.
- No full Xcode packaging, device installation, live walking directions, or visual UI testing performed in this task. Track B integration and on-device verification remain next.

## Handoff History

### 2026-11-12 — Antigravity (UI & Loading Screen Polish + Rich Animations Across App)
- **Action:**
  - **Upgraded Loading Screen (`FindMyToiletApp.swift`):** Added `LoadingStageAuraView` (3 expanding concentric Eurovision pink/violet/mint soundwave ripples, rotating dual stage spotlight beams, pulsing central aura, and 6 twinkling stage starlight particles), upgraded `LoadingOrbitView` with dual counter-rotating satellites (`music.note` + inner `sparkles` with breathing scale pulses and a 3-dot comet trail), upgraded `LoadingEqualizerView` to an 11-bar multi-color `CAKeyframeAnimation` concert wave, added a breathing emblem glow, and added a smooth scale+opacity exit transition.
  - **Upgraded Global UI, Micro-Interactions & Animations (`FindMyToiletApp.swift`, `EventHomeView.swift`, `VisitGuideViews.swift`, `PlaceFeatureViews.swift`, `FavoriteOrganizerView.swift`, `MoreView.swift`, `ProfileView.swift`, `ToiletDetailView.swift`):**
    - Added reusable `CardPressButtonStyle` for tactile spring press feedback across cards and bento tiles, plus `@Namespace` `.matchedGeometryEffect` sliding capsule indicators in `EventTabBar` and Map/List display mode switches.
    - Added SF Symbol animations (`.symbolEffect(.bounce)` and `.symbolEffect(.variableColor.iterative)`) and `.contentTransition(.numericText())` across tabs, counters, favorites, and milestones.
    - Upgraded `EventLandingView` with staggered spring entrance animations on the hero card and category bento grid, live waveform animation, and breathing logo glow.
    - Upgraded `PersonalProgrammeView`, `NextPlanCard`, and `PersonalPreparationView` with animated checklist insertions/removals, checkmark bounce, and a 100%-complete celebration badge.
    - Enhanced `VisitorHelpView` (`BG / EN · Разговорник`) with interactive speaking state highlighting, stop/play toggle, phonetic transliteration, and **offline Bulgarian voice pronunciation (`AVSpeechSynthesizer`)**.
- **Verification:** Passed all **130 / 130 XCTests** + iOS 17 Simulator `swiftc -typecheck` across all 33 app Swift files (`0` errors) + `plutil -lint`.

### 2026-11-12 — Antigravity
- **Action:** Created [AGENTS.md](AGENTS.md), [HANDOFF.md](HANDOFF.md), and `.agents/rules/collaboration.md` to establish the two-agent relay workflow and responsibility split.
