# Eurovision Burgas 2027

A Eurovision-themed iPhone city guide for Burgas. Discover useful places nearby, find a walking route, save favourites, and share reviews and photos with other visitors.

The app has a Bulgarian interface and combines an interactive city map with community contributions.

## Explore Burgas

| Category | What you can find |
| --- | --- |
| Toilets | Nearby facilities, prices, opening hours, accessibility and essential amenities |
| Restaurants | Places to eat, shared reviews and photos, and Google reviews |
| ATMs | Nearby cash machines and directions |
| Supermarkets and shops | Everyday shopping, including nonstop shops |
| Health | Hospitals and pharmacies, with 24/7 badges for known round-the-clock locations |
| Petrol stations | Fuel stops, place information and directions |
| EV charging | Charging locations and links to their operators |
| Transport | Stops, walking directions and access to Burgasbus information |

## Personal city guide additions

- **My programme:** add, edit and delete personal events; see the ongoing/next plan on the event home screen; optionally request a local reminder 30 minutes before. Dates use Burgas time. No official event dates are invented.
- **Preparation:** a custom checklist with progress and a share action. Existing checklist ticks are preserved.
- **Favourites:** category browsing, private collections and notes, name/distance sorting, a mixed-category map, and sharing names/addresses/map links without private notes.
- **Map:** native clusters, zoom-to-group, a picker for overlapping places, optional satellite view from More, and approximate walking/distance labels. Estimates use straight-line distance; actual routes remain in the existing navigator.
- **Place details:** category-specific optional information (menu/booking links and cuisine; ATM bank/services/access; shop type/payment; health phone/services/languages; fuel types/facilities; EV connectors/power/operator; transport route labels).
- **Freshness:** last visitor review on toilets; closing-soon notice based on known schedules, including overnight and overlapping shifts.
- **Profile / More:** private contribution milestones, a report inbox shortcut for administrators, and an offline Bulgarian/English phrasebook.

Personal plans and checklists stay on the device. Collections and notes stay on that device and are separated by signed-in account and backend. These local additions are not cross-device sync. Favourite places retain their existing cloud sync. Shared place details use the optional migration below.

**One manual database step:** run [Backend/place-features.sql](Backend/place-features.sql) in the existing Supabase project to enable saving shared category details. This adds one nullable column and keeps the current permissions: users add their own places; administrators edit existing places. Until then, existing records remain readable and places can still be saved without the new details. The app explains a missing setup instead of blaming Wi-Fi. This script has not been run against the live project.

Live bus feeds, real-time charger availability, verified official event schedules, booking/payment transactions and a full English translation are not activated by these changes. See [the selected feature scope](FEATURES.md).

## Features

- **Interactive map:** browse by category, search for places, and explore the area after moving the map.
- **In-app directions:** follow a walking route with an updating location marker.
- **Community reviews:** star ratings, comments, photos and toilet amenity observations.
- **Profiles:** profile pictures, public contributions and links to reviewers' profiles.
- **Favourites:** save places across the app's categories and revisit them from your profile or the favourites tab.
- **Shared contributions:** registered users can add places, while administrators manage listings and moderate contributions.
- **Place details:** opening hours, addresses, websites and available contact information.
- **Event experience:** a themed welcome page, launch animation and preparation checklist.

Google reviews appear through Google's official Places UI Kit component inside the app. Google ratings and community ratings are displayed separately.

Transport supports a Burgasbus feed integration; live bus positions require provider access and a configured feed server.

## Technology

- **SwiftUI** for the native iPhone interface.
- **MapKit and Core Location** for maps, place discovery, location and routes.
- **Supabase** for shared accounts, profiles, places, reviews and favourites.
- **SQLite** for the on-device demonstration database.
- **WKWebView and Google Places UI Kit** for the Google reviews component.

The app targets **iOS 17 or later** and uses no third-party Swift packages.

## Run the app

1. Clone this repository and open [Eurovision Burgas 2027.xcodeproj](Eurovision%20Burgas%202027.xcodeproj) in Xcode with an iOS 17 or later SDK.
2. Select the **Eurovision Burgas 2027** scheme and an iPhone simulator or connected iPhone.
3. For a physical iPhone, select your development team under **Signing & Capabilities**.
4. Press **Run** or **⌘R**.

The Xcode project, scheme and app are named **Eurovision Burgas 2027**. Internal Swift source/module names remain `FindMyToilet` for compatibility.

Shared features use a configured Supabase backend. Connection instructions and database permissions are documented in [Backend setup](Backend/SETUP.md). Feature-specific database scripts and guides are in [Backend](Backend).

## Project structure

| Folder | Contents |
| --- | --- |
| [FindMyToilet](FindMyToilet) | Swift source, app assets and configuration |
| [Eurovision Burgas 2027.xcodeproj](Eurovision%20Burgas%202027.xcodeproj) | Xcode project and shared scheme |
| [FindMyToiletTests](FindMyToiletTests) | App regression tests |
| [Backend](Backend) | Supabase setup, feature migrations, source catalogues and transport integration |
| [Database](Database) | Local database schema |
| [GoogleReviewsWidget](GoogleReviewsWidget) | Hosted Google reviews component and its setup guide |
| [Design](Design) | App artwork generators |

See [Testing](TESTING.md) for verification notes and [the project plan](PLAN_BG.md) for the original diploma scope.
