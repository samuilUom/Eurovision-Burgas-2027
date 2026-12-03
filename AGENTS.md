# Multi-Agent Collaboration Rules (Antigravity + ChatGPT Pro / Codex)

This repository (**Eurovision Burgas 2027**) is actively developed by two AI agents working in relay: **Antigravity** and **ChatGPT Pro (Codex)**. Every agent working in this repository MUST follow these rules before and after making changes.

## 1. Required Protocol on Every Task
1. **Read `HANDOFF.md` First:** Before editing any file, read [HANDOFF.md](HANDOFF.md) and run `git status` / `git diff` to see the latest changes made by the other agent.
2. **Re-read Before Writing:** Always read the latest version of a target file immediately before editing it so you never overwrite uncommitted changes from the other agent.
3. **Verify Before Handing Off:**
   - Run full iOS 17 Simulator Swift source typechecking (`swiftc -typecheck` across all `FindMyToilet/*.swift`).
   - Run the Swift XCTest regression suite (`FindMyToiletTests/FindMyToiletTests.swift`).
   - Validate `FindMyToilet/Info.plist`, `FindMyToilet/PrivacyInfo.xcprivacy`, and `Eurovision Burgas 2027.xcodeproj/project.pbxproj` with `plutil -lint`.
4. **Update `HANDOFF.md` Last:** At the end of your turn, append or update the **Latest Handoff** section in [HANDOFF.md](HANDOFF.md) with:
   - Which agent made the change (`Antigravity` or `Codex`)
   - Files created or modified
   - Verification / test counts run
   - What is ready for the other agent next

---

## 2. File & Responsibility Split

To prevent merge conflicts when working in parallel, responsibilities are divided by layer:

### Track A — ChatGPT Pro / Codex (Data Models, Backend SQL & Catalogues)
- **Primary Focus:** Data modeling, business logic, Supabase PostgreSQL migrations & RLS policies, local SQLite persistence, and verified Burgas JSON catalogues.
- **Primary Files:**
  - `Backend/*.sql`, `Backend/*.json`, `Backend/tests/*`, `Database/*`
  - `FindMyToilet/Models.swift`
  - `FindMyToilet/PlaceFeatures.swift`
  - `FindMyToilet/VisitGuide.swift`
  - `FindMyToilet/CityPlaces.swift`
  - `FindMyToilet/CityFavorites.swift`
  - `FindMyToilet/CommunityPlaces.swift`
  - `FindMyToilet/RestaurantCommunity.swift`
  - `FindMyToilet/BurgasTransit.swift`
  - `FindMyToilet/CloudClient.swift`, `FindMyToilet/CloudError.swift`, `FindMyToilet/Database.swift`

### Track B — Antigravity (UI/UX, SwiftUI Views, Design Plugins & Cross-Verification)
- **Primary Focus:** SwiftUI view hierarchy, visual polish, accessibility, interactive map/cluster UX, artwork generation, and UI redesigns powered by **Mobbin**, **Figma**, and **Canva** plugins, plus live **Supabase** MCP checks.
- **Primary Files:**
  - `FindMyToilet/EventHomeView.swift`
  - `FindMyToilet/DiscoverView.swift`
  - `FindMyToilet/CityMapView.swift`
  - `FindMyToilet/ToiletDetailView.swift`
  - `FindMyToilet/RestaurantDetailView.swift`
  - `FindMyToilet/PlaceFeatureViews.swift`
  - `FindMyToilet/FavoriteOrganizerView.swift`
  - `FindMyToilet/VisitGuideViews.swift`
  - `FindMyToilet/ProfileView.swift`
  - `FindMyToilet/MoreView.swift`
  - `FindMyToilet/CityPlaceEditor.swift`, `FindMyToilet/ToiletEditor.swift`, `FindMyToilet/Editors.swift`
  - `Design/*`

### Shared Integration Files (Coordinate via `HANDOFF.md`)
- `FindMyToilet/AppStore.swift`, `FindMyToilet/FindMyToiletApp.swift`, `FindMyToilet/RouteView.swift`
- `FindMyToiletTests/FindMyToiletTests.swift`
- `Eurovision Burgas 2027.xcodeproj/project.pbxproj`
- `FEATURES.md`, `TESTING.md`, `HANDOFF.md`

---

## 3. Project Guardrails (Applies to Both Agents)
- **No Unverified Facts:** Never invent Burgas place coordinates, opening hours, 24/7 badges, or Eurovision programme dates. Unknown data must remain explicitly unknown (`nil`).
- **Preserve Existing Data & Compatibility:** Keep backward-compatible decoding for legacy saved places, reviews, and favorites.
- **No Third-Party Swift Packages:** Target iOS 17+ using native Apple frameworks (`SwiftUI`, `MapKit`, `CoreLocation`, `SQLite3`, `WebKit`).
