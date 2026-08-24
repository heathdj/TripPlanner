# Trip Planner Journal

## The Big Picture

Trip Planner is the travel notebook that wants to grow up into a real planning assistant. Right now it is a clean SwiftUI starter app, but the issue list tells the bigger story: trips with flexible dates, itinerary stops, maps directions, reusable interests, generated plans, budgets, diary entries, weather, QR sharing, and eventually a backend for shared trips.

Think of the current app as an empty suitcase on the bed. The suitcase is open, the tags are attached, and the packing list is written. The next work is deciding what goes in first and making sure it fits without wrinkling everything else.

## Architecture Deep Dive

The app currently has three main stations:

- `Trip_PlannerApp` is the front door. iOS launches here, then hands the user to the root SwiftUI view.
- `ContentView` is the current lobby. It still says "Hello, world!", which is useful because it proves the wiring works, but it is not yet the travel-planning experience.
- The test targets are the quality desk. Unit tests use Swift Testing for focused checks, and UI tests use XCUIAutomation for end-to-end app behavior.

As the app grows, the clean shape will likely be:

- Views handle presentation and user interaction.
- Models describe trips, itinerary items, budgets, diary entries, and sharing state.
- Services handle boundaries such as persistence, Apple Maps, Foundation Models, QR import/export, networking, and authentication.

That separation matters because a trip planner can become a junk drawer quickly. If the view starts doing model decisions, networking, persistence, and formatting, every new feature becomes harder than the last. Good architecture keeps each piece doing its own job.

## The Codebase Map

- `Trip Planner/Trip_PlannerApp.swift`: App entry point and root scene.
- `Trip Planner/ContentView.swift`: Current root SwiftUI view.
- `Trip Planner/Assets.xcassets`: App assets and colors.
- `Trip PlannerTests/Trip_PlannerTests.swift`: Swift Testing unit test target.
- `Trip PlannerUITests/Trip_PlannerUITests.swift`: UI automation tests.
- `Trip PlannerUITests/Trip_PlannerUITestsLaunchTests.swift`: Launch/performance UI test coverage.
- `AGENTS.md`: Practical project memory for future Codex sessions.
- `Journal.md`: This learning journal, updated when the project teaches us something.

## Tech Stack & Why

SwiftUI is the right starting point because this app will be state-heavy and view-driven: trip lists, detail screens, editors, budgets, diary timelines, sharing flows, and generated plan review screens all benefit from declarative UI.

Swift Testing is in place for unit tests because it is the modern Apple testing framework and reads cleanly for model and service behavior. It should be especially useful once budget math, itinerary grouping, date-window logic, and import/export behavior arrive.

XCUIAutomation is present for UI tests because travel planning has workflows, not just screens. Creating a trip, editing stops, saving a generated plan, or revoking shared access should eventually be tested the way a user actually moves through the app.

GitHub issues are currently acting as the product roadmap. That is useful: each issue is a visible promise, and implementation can stay focused by closing one promise at a time.

## The Journey

### 2026-07-31: Repository Access Confirmed

We verified that the local checkout points to `https://github.com/heathdj/TripPlanner.git`, which resolves to `heathdj/TripPlanner`.

The connected GitHub app can read the repository and reports admin, maintain, pull, push, and triage permissions. The GitHub CLI can also read the issue backlog.

The issue board currently has `#1` through `#35`. Issue `#9` is closed, and the rest are open. The backlog sketches a clear roadmap from app foundation through sharing backend operations tests.

Lesson learned: before touching code, confirm the map. A local folder, an Xcode project, and a GitHub repo need to agree about what project we are actually working on.

### 2026-07-31: Documentation Baseline Created

This project did not yet have `AGENTS.md` or `Journal.md`, so we created both. That gives future work a memory: what the app is, what conventions matter, where the code lives, and what we have already learned.

The practical benefit is less repetition. The next engineer does not have to rediscover that the module name is `Trip_Planner`, the project path contains spaces, or the app is still at starter-template stage.

### 2026-07-31: The Issue-To-PR Conveyor Belt

We established the working rhythm for future feature work: start by getting the latest from GitHub, branch from `main`, code the issue, test it, then stage, commit, push, and open a pull request.

This is the engineering equivalent of mise en place in a kitchen. Ingredients first, clean station, one dish at a time. The payoff is that every issue gets a traceable branch, every branch gets tested before review, and GitHub stays the source of truth instead of becoming a scrapbook of half-finished ideas.

### 2026-07-31: Issue #1 Builds the Lobby

Issue `#1` turned the starter "Hello, world!" room into the app's first real lobby: a SwiftUI tab foundation with a Trips dashboard, Settings screen, sample trip summaries, and reusable Liquid Glass panels.

The architectural lesson is simple: even a foundation needs real shapes. We added `Models`, `Stores`, `Services`, `Views`, `Components`, and `Resources` before the app became large enough to demand them, but not so much structure that the project feels like a filing cabinet with no papers in it.

Validation had one environment-shaped pothole on the first pass: the test runner could not see a concrete simulator until Xcode's default device was set to iPhone 17 Pro. Once the simulator was available, the full test plan passed. That is a good reminder that test infrastructure is part of the app's plumbing, not just background noise.

### 2026-07-31: Issue #2 Gives Trips a Calendar Spine

Issue `#2` taught the app the difference between "how long am I away?" and "when could this happen?" A trip can now have a 15-day possible window while still being a 4-day trip, which is exactly how real travel planning works when flights, PTO, school calendars, and weather all argue at once.

SwiftData became the pantry for durable trip facts: trips, reviewed plans, and travel defaults now persist locally. The dashboard speaks in three separate ideas: travel window, trip duration, and possible start dates. Settings owns the default trip duration and default window length, so future trip creation has sensible starting points instead of magic numbers hiding in a view.

The main engineering lesson: date math should be boring on purpose. Normalize to start-of-day, clamp invalid values, count inclusively, and test the edge cases. Calendars are where off-by-one bugs like to rent apartments.

### 2026-07-31: Issue #36 Lets the App Change Clothes

Issue `#36` gave Trip Planner a small wardrobe of app icons. The default Map Pins icon now sits beside Compass Spark, Layered Itinerary, and Route Case, and Settings can ask iOS to switch between them using the supported alternate-icon API.

The important pattern is that Settings does not pretend icon changes are guaranteed. Some devices do not support alternate icons, and iOS can reject a change, so the UI reports failures without damaging the current selection. Personalization should feel optional and reversible, not like a trapdoor.

Bug follow-up: the first Settings preview tried to load the raw icon layer filenames directly. Those files live inside Icon Composer bundles, so they are not ordinary named images at runtime. The fix was to mirror the same artwork into dedicated preview image sets in `Assets.xcassets`, keeping the real `.icon` bundles for iOS and giving SwiftUI a dependable image catalog lookup.

### 2026-08-05: Issue #3 Sorts the Suitcases by Distance

Issue `#3` gave the dashboard a traveler's sense of "near me" without making location a toll booth. Trips now have optional coordinates, Settings owns the user's preferred unit and Near You radius, and the dashboard only asks for location after the user taps the button.

The important architectural trick is that location is seasoning, not the meal. Without permission, Open Trips and Closed Trips still render normally. With permission, nearby open trips are promoted into their own section and removed from Open Trips so the same trip does not show up wearing two name tags.

Core Location also reminded us to keep privacy workflows explicit. A denied or restricted status is not an error avalanche; it is a state the UI can explain, with a clear path to system Settings when the user wants to change their mind.

### 2026-08-05: Issue #4 Turns the Dashboard Into a Control Tower

Issue `#4` changed the dashboard from a list of pretty cards into a real scanning surface. Cards now carry the facts a traveler reaches for first: destination, travel window, trip duration, travelers, progress, and nearby distance when location has promoted the trip.

The detail sheet is the airport gate display for a single trip. It uses the same `Trip` model data, then adds a hero, facts, saved plan summary, and itinerary items. The saved plan section queries SwiftData directly, which matters because details should update when a reviewed plan is saved instead of showing yesterday's boarding pass.

The lesson here is that "polished" is not just color and blur. Polish is hierarchy: the list answers "what needs my attention?", and the sheet answers "what is inside this trip?" without making the user decode a pile of equal-weight labels.

### 2026-08-05: Issue #5 Gives Each Stop Its Own Compass

Issue `#5` turned itinerary lines from plain text into real trip stops. Each item now knows its name, notes or address, category, day number, and optional coordinates. That lets the detail sheet treat a hotel, taco stop, hike, and ferry ride differently without inventing four separate mini-models.

The Maps behavior follows a practical rule: if we have coordinates, route to the pin; if we only have generated text, build a destination search that includes the trip location. Missing coordinates are not a failure case. They are just a fuzzier kind of destination, so the UI still offers directions instead of making the user copy text by hand.

### 2026-08-05: Issue #6 Lets Preferences Have a Memory

Issue `#6` gave travelers a reusable activity palette. Suggested interests cover the common travel moods, and custom interests catch the personal details: pottery, gardens, jazz clubs, or whatever else makes a trip feel like theirs.

The design choice is privacy-first persistence. Interests live in `TravelSettings`, stay local across launches, and are only meant to leave the device when the traveler explicitly asks for plan generation. The model gets better context, but the app does not quietly turn preferences into background chatter.

### 2026-08-07: Issue #7 Brings in the On-Device Travel Brain

Issue `#7` added the app's first Foundation Models workflow. Trip details, flexible window, duration, traveler count, theme, and selected interests now feed an on-device `LanguageModelSession`, which returns a typed `@Generable` draft instead of loose text soup.

The important boundary is the sanitizer. The model can suggest, but the app still checks the passport: generated days are clamped to the trip duration, categories map into the app's supported itinerary types, blank text gets safe fallback copy, and the result stays a draft. Nothing is saved automatically, because AI output should go through customs before entering the real itinerary.

Small war story: Apple's docs show `GenerationID` inside a nested generated item example, but this SDK's macro expansion rejected it because `GenerationID` did not conform to the generated-content protocols. We removed it and let Trip Planner create UUID-backed `ItineraryItem` values after sanitization, which is cleaner for our model anyway.

Follow-up bug: the generated draft feature depended on an existing trip, but the dashboard `+` button was still an empty action. That meant the front door to the feature looked real but opened into a wall. The fix was to add a small New Trip sheet, save the seed trip first, then open Trip Details and start the on-device draft flow there. The generated itinerary still stays unsaved until a later review/save feature exists.

Second follow-up: Settings needed a sturdier memory. SwiftData persisted the settings row, but array-style interest updates are easy to make in a way that looks changed on screen while not giving the persistence layer a clean reassignment to save. We moved interest edits to explicit array replacement, added a tiny `TravelSettingsStore` for the one-settings-row rule, and made Dashboard load that row before New Trip uses defaults. Destination entry also learned to ask MapKit for location completions, so travelers can pick real cities, regions, and countries instead of typing everything from scratch.

Third follow-up: the settings row still made the UI too fragile. If SwiftData did not hand Settings a row at exactly the right moment, Trip Defaults and Activity Interests became blank restaurant menus: nice section titles, no food. The fix was to move user preferences to `@AppStorage`, storing simple values directly in `UserDefaults` and JSON-encoding the interest arrays. SwiftData remains the suitcase for real trip records and reviewed plans; AppStorage is the jacket pocket for small personal preferences the UI must always be able to read instantly.

### 2026-08-07: Issue #8 Puts AI Output at the Editing Desk

Issue `#8` added the guardrail that generated plans needed from the start: the model can draft, but the traveler gets the final say. Generation now opens a review sheet where the title, overview, item names, notes, categories, and day assignments can all be changed before anything touches the real trip.

The persistence rule is intentionally strict. Saving a reviewed plan replaces the previous reviewed plan for that trip, sorts named items by day, drops blank items, updates the trip itinerary, and keeps items compatible with Apple Maps. Cancel is just closing the notebook without tearing out any pages: the existing trip stays untouched.

The engineering lesson is that AI workflows need a customs checkpoint. Generated data is useful cargo, but it should be inspected, edited, and stamped by the user before it becomes app state.

Follow-up bug: editable rows inside `Form` need careful button behavior. The first review sheet put a trash button in a row that also had form controls, and taps could be stolen by the row's picker-style interaction. The fix was to make row actions explicit borderless icon buttons, add native swipe-to-delete, and make manual additions pass through a green checkmark before they become real plan items. We also taught generated and saved plans to keep only one departure event, because a trip only needs one "time to go home" moment.

Second follow-up: a newly generated trip needs a clear finish line. The detail sheet now treats the auto-generation path like a provisional workspace: Cancel can discard it before review is saved, and Save only lights up after the reviewed plan has been saved. That makes the lifecycle visible instead of hiding the important decision behind a generic Done button.

Third follow-up: presentation state should travel with the thing being presented. Dashboard originally carried the selected trip and "start generated flow" as separate state values, which let the detail sheet open in normal Done mode when SwiftUI evaluated the sheet at the wrong moment. We wrapped the trip and its presentation mode together so a new generated trip cannot forget that it is provisional.

Fourth follow-up: a button named Save should save, not merely close the curtain. The generated trip detail sheet now performs an explicit final context save and tells Dashboard the provisional trip is confirmed, which makes the new open trip visible after dismissal instead of relying on earlier intermediate saves.

Fifth follow-up: Dashboard needed to confirm the saved trip by identity, not by trusting the sheet's model reference. The save callback now fetches the trip by UUID, updates the persisted instance, and clears the presented sheet state. That gives the `@Query` driving Open Trips the best chance to see the exact saved row.

Sixth follow-up: the cleanest generated-trip lifecycle is "draft in memory, insert on final Save." Creating a trip before review made every later button responsible for preserving a provisional database row. Now the new trip stays in memory until the user presses the top-level Save, which inserts it once with the reviewed itinerary. Cancel cleans up any reviewed-plan draft rows so abandoned generated trips do not leave orphaned data behind.

Seventh follow-up: the simulator finally told the truth with a Core Data migration error. `TravelSettings` had gained mandatory array attributes after earlier builds already created stores without those columns. SwiftData could not invent values during lightweight migration, so the whole container failed to load and no trips could persist. The active settings UI already uses AppStorage, so the fix was to make those legacy SwiftData arrays optional and normalize nil to empty arrays in code.

Eighth follow-up: Swift 6's default main-actor isolation is a strict maître d'. It noticed two places where UI-bound work and pure value conversion were standing in the wrong line. Apple Maps launching now declares its main-actor boundary directly, and the editable itinerary conversion helpers are explicitly nonisolated because they only copy value data.

### 2026-08-08: Issue #45 Lets Travelers Add Real Places, Not Just Text

Issue `#45` moves manual itinerary editing from "type whatever you remember" toward "pick the real place, then tweak it." Each editable itinerary item now has a MapKit-powered place finder scoped by the trip destination and, when permission exists, the traveler's current location. Selecting a result fills the name, address, coordinates, phone number, and MapKit place identifier, but the fields stay editable because travel planning always has exceptions.

The architecture lesson is to save facts, not framework objects. `MKMapItem` is useful while searching, but the app stores small durable values on `ItineraryItem`: coordinates for directions, a formatted address for humans, and optional metadata for richer future features. That keeps SwiftData persistence boring, which is exactly what persistence should be.

Follow-up bug: MapKit's region can be a polite suggestion instead of a locked door. Activity search originally biased results near the traveler, but it could still offer places on another continent. The fix was to use the same Near You radius from Settings, make MapKit's region priority required, and filter resolved map items by actual distance from the current location when available.

### 2026-08-08: Issue #46 Teaches Activities to Remember Place Facts

Issue `#46` added a place-details notebook to each itinerary item. Apple Maps can provide trustworthy facts like phone numbers, websites, categories, time zones, and attribution; travelers can provide the squishier bits like hours notes and cost guidance when the provider has nothing useful to say.

The key rule is source tags. Provider values and manual values wear different badges, and refreshes are polite: they update provider-sourced data but do not stomp on a user's correction. That turns refresh into a helpful clerk, not a paper shredder.

Follow-up: generated plans now visit the place-details desk before the traveler reviews them. The model still drafts the ideas, but MapKit gets a chance to attach real provider facts first. If a generated stop cannot be resolved, it stays editable instead of blocking the sheet.

### 2026-08-08: Issue #49 Gives Trips a Real Lifecycle

Issue `#49` replaced the old open/closed light switch with a travel-sized state machine: open ideas, planned trips with exact dates, active trips that are happening now, and closed trips that remember whether they completed or were cancelled.

The trick was keeping flexibility and commitment separate. The flexible window is still the planning sandbox, while an exact start date is an optional stake in the ground. The lifecycle service is the gate agent: it checks that a trip fits inside the window, moves planned trips back to open when the exact date is cleared, and requires explicit actions before anything becomes active or closed.

Migration stayed boring on purpose. New SwiftData fields are optional so existing stores do not need Core Data to invent mandatory values. Old closed trips normalize to `completed`, and open trips with an exact date normalize to `planned`. It is not glamorous, but after the previous migration scar tissue, boring persistence is the victory lap.

Follow-up bug: saved itinerary cards had plenty of useful action buttons, but the card itself was a locked display case. Tapping an existing item now opens the same style of editable form used during plan review, then writes the edited item back into the trip by stable UUID. The lesson is simple: once users can save generated details, the saved version needs the same editing door.

Second follow-up bug: "plan progress" was too vague because it counted a stored number instead of what the traveler could actually see. Progress now treats itinerary items with exact map coordinates as planned, and unresolved search-style items as not yet planned. Four stops with three exact places reads as `3 of 4 planned`, which makes the progress bar a map-detail meter instead of a mystery gauge.

Third follow-up bug: action buttons inside rich itinerary cards tried to share one skinny row on compact phones, so labels like Directions and Refresh folded into letter towers. The fix was to make the actions a responsive grid with one-line labels, letting buttons wrap as whole controls instead of crushing the text.

### 2026-08-08: Issue #50 Makes Lifecycle Controls Obvious

Issue `#50` turned the lifecycle state machine into controls a traveler can actually understand. Open trips now say "Set Exact Dates" and show the calculated end date before saving. Planned trips can clear that exact date and fall back to open. Open and planned trips can become active from the detail screen or dashboard cards, while active trips get a distinct "Finish Trip" action. Cancelling is explicit and destructive wherever it appears.

The dashboard now reads like an operations board: Active first, then Near You as a proximity spotlight, then Planned, Open, and Closed. Active trips no longer disappear into the nearby bucket, and closed cards show whether the trip was completed or cancelled.

Build war story: Swift 6 with default MainActor isolation is strict about even harmless-looking value helpers. Pure values like distance units, suggestions, summaries, and generated-plan statuses needed to opt out of UI isolation so SwiftData models and Swift Testing macros could use them without pretending they belong to the main actor. The fix was not to slap `@MainActor` everywhere; it was to mark pure helpers `nonisolated` and keep UI-owned services on the main actor.

### 2026-08-08: Issue #51 Adds a Polite Activation Nudge

Issue `#51` teaches Trip Planner to ask, not nag. A planned trip can prompt when its exact start is close, an open or planned trip can prompt when the traveler is physically near the destination, and when both are true the app shows one combined prompt instead of two competing interruptions.

The prompt state lives in AppStorage because it is preference-like memory: last prompt reason, Not Now cooldown, and Don't Ask Again suppression. Settings can tune date lead time, disable date or proximity prompts, and reset suppressed prompts. Trip Details can reset suppression for one trip. That makes the prompt system feel reversible rather than bossy.

The date math is deliberately calendar-based and time-zone aware. Travel days are not stopwatch intervals; they are local calendar days at the destination. The service accepts a destination time zone and falls back gracefully when location is denied, stale, or unavailable, so date prompts never depend on location permission.

### 2026-08-09: Issue #13 Turns Active Trips Into Checklists

Issue `#13` changes progress from "how complete is this plan?" to "how much of this active trip is done?" once the traveler starts moving. Itinerary items now have three small but important states: planned, done, and skipped. Done items carry a timestamp, skipped items stay visibly skipped, and the progress bar counts `done / total` so a skipped stop never pretends to be completed.

The subtle engineering move was making the new Codable fields kind to old saved trips. Older itinerary payloads do not know what a completion state is, so decoding defaults them to planned instead of blowing up the trip store. That is the difference between adding a drawer to the kitchen and accidentally locking everyone out of the house.

The UI follows the lifecycle boundary. Open and planned trips still measure exact-place planning progress, while active and closed trips show completion progress. Only active trips get Done, Skip, and Undo actions, and the edit sheet lets travelers correct the completion time because "I did this at 2 PM" is a travel fact, not a guess.

### 2026-08-09: Issue #52 Puts Active Trips at the Front Door

Issue `#52` makes launch feel less like opening a filing cabinet and more like walking into an airport with your current boarding pass already pulled up. If there is one active trip, Trip Planner opens it once after startup. If there are several, it shows a chooser sorted so trips that are actually current today come first, then by start date and title.

The important product promise is "front and center, not trapped." Every launch path includes a clear Go to Dashboard action that dismisses the experience without changing trip state, and the dashboard keeps a shortcut for reopening active trips later. The app also gives active-trip launch priority over activation prompts so two modal requests do not pile onto the screen like impatient clerks.

### 2026-08-09: Issue #60 Removes the Dashboard Megaphone

Issue `#60` cuts the standalone Flexible Travel Windows card from the dashboard. The app still stores, validates, edits, and displays travel-window dates where they help: trip creation, trip details, and trip cards. What disappeared was the big explanatory billboard that repeated the concept every time the traveler opened the dashboard.

The lesson is that dashboard real estate should earn its rent. If a card does not help someone choose the next action, it becomes lobby furniture. Removing it also let us delete its private stat-pill helper and add a UI test that watches for the old copy staying gone while date context remains visible on real trip cards.

### 2026-08-09: Issue #53 Makes the Launch Door Testable

Issue `#53` is the seatbelt pass for the lifecycle work. The app already knew how to plan, activate, close, prompt, and route active trips at launch; now the tests pin those behaviors down so future features cannot quietly move the furniture.

The useful trick was adding a UI-test-only seed switch. Instead of asking the simulator to tap its way into three elaborate states before each test, the app can launch with zero, one, or multiple active trips already in persistence. That turns launch routing into a controlled experiment: no active trips shows the dashboard, one active trip opens details, and many active trips shows the chooser once.

There was also a timing bug hiding in plain sight. SwiftData queries can start empty before seed data arrives, so the dashboard could decide "no active trip launch needed" too early and spend its one startup ticket. The fix was to wait for real trip data before consuming that decision. It is the software equivalent of checking the mailbox after the mail has actually been delivered.

### 2026-08-10: Issue #59 Gives Generated Plans a Bouncer

Issue `#59` adds a firm door policy to generated itineraries. The model can still suggest a draft, but vague placeholders like "Visit a museum" or "Have lunch" do not get waved through just because they arrived in structured JSON. Named places, named restaurants, and useful boundary events are welcome; generic filler goes home.

The key lesson is that prompts are requests, not contracts. FoundationModels guided generation gives the app a typed shape, which is great, but it cannot fully understand product policy like "arrival is okay on day one, departure is okay on the final day, and lunch needs a real restaurant name." That policy belongs in deterministic post-generation validation where tests can pin it down.

MapKit enrichment now has a clearer fallback story too. If a generated place cannot be resolved into provider-backed details, the review sheet marks it as needing exact-place review instead of pretending it is settled. The user still gets the review-before-save workflow, and the app stays honest about what it knows.

### 2026-08-22: Issue #68 Removes Internal Developer Text from Trip Cards

A pre-submission review caught that `NewTripView` was setting the trip's `highlight` field to `"Ready for an on-device generated draft."` whenever the user skipped the theme field. That string reads like an engineer's TODO note, not travel copy, and it appeared prominently on every dashboard card and in the detail hero for any trip created without a theme.

The fix is a one-line change: `highlight: trimmedTheme` instead of the ternary that injected the fallback. An empty `highlight` is valid and intentional — the views now guard against rendering an empty `Text` that would leave a visible blank gap. Both `TripSummaryCard` in the dashboard and `DetailHero` in the detail view now skip the highlight line entirely when the field is empty.

The broader lesson is that fallback copy meant to help developers understand a placeholder state has no place in production data. If a field is optional, the UI should handle its absence gracefully rather than filling it with internal language.

A unit test pins the fix: a `Trip` with an empty `highlight` must carry that empty value through `summary()` without acquiring any injected text. A new UI test seed scenario (`openTripNoTheme`) populates an open trip with an empty highlight and verifies the developer string is absent from the live dashboard.

### 2026-08-10: Pre-Release Means No Training Wheels

The app stopped auto-loading sample trips for normal launches. Sample data is great scaffolding while building screens, but pre-release testing needs the same blank slate a real traveler gets on first install. Startup still creates settings, because preferences are plumbing; it no longer creates trips or reviewed plans, because those are user data.

The dashboard now greets that empty store with `ContentUnavailableView`, which is SwiftUI's built-in way to say "there is nothing here yet" without making the app feel broken. The difference matters: an empty app should feel ready, not abandoned.

## Dev Log

### 2026-08-23: Issue #94 — New Trips Missing Coordinates — Never Appear in Near You

**What changed:** Trips created via `NewTripView` had no latitude/longitude stored. `DestinationSuggestionService` uses `MKLocalSearchCompleter` which returns text completions only — no coordinates. `selectSuggestion` set the destination text but never resolved or stored a coordinate, so `createTrip()` always passed `latitude: nil, longitude: nil`. `TripStore.distanceMeters` returns `nil` for trips without coordinates, permanently excluding them from Near You. Fix: added `resolveCoordinate(for:)` to `DestinationSuggestionService` — fires a follow-up `MKLocalSearch` when a suggestion is selected. `NewTripView` stores the result in `@State private var destinationCoordinate`, clears it on manual text edits, and passes it to `Trip` at creation time.

**Tests added:** `tripsRequireCoordinatesToAppearInNearYou` verifies that two trips at the same destination — one with coordinates, one without — produce different grouping results.

### 2026-08-23: Issue #78 — Remove Redundant startUpdatingLocation from LocationService

**What changed:** `requestCurrentLocation()` called both `manager.startUpdatingLocation()` and `manager.requestLocation()` back-to-back. These are two different delivery mechanisms: `startUpdatingLocation` begins continuous delivery (requires explicit `stopUpdatingLocation` to end), while `requestLocation` is a one-shot request that automatically stops on delivery. The combination could cause `didUpdateLocations` to fire from the continuous stream before `requestLocation` delivers, leading to `stopUpdatingLocation` being called early and potentially racing with the one-shot request. Removed `manager.startUpdatingLocation()` — `requestLocation()` is sufficient for the one-shot pattern the service intends.

**Tests added:** `locationServiceInitializesWithoutRequestingLocation` verifies `LocationService` starts in a quiet state: `isRequestingLocation == false`, `currentLocation == nil`, `errorMessage == nil`.

### 2026-08-23: Issue #77 — Collapse Empty Dashboard Sections

**What changed:** The dashboard unconditionally rendered all five sections (Active Trips, Near You, Planned Trips, Open Trips, Closed Trips), showing placeholder empty-state messages even when irrelevant. A user with only open trips saw four empty sections with no content. Applied conditional rendering: Active Trips shows only when `activeTrips.isEmpty == false` (the `ActiveTripShortcut` banner already handles re-entry); Near You shows only when `locationService.canUseLocation || nearbyTrips.isEmpty == false`; Planned Trips shows only when `plannedTrips.isEmpty == false`; Open Trips always shows (primary CTA); Closed Trips shows only when `closedTrips.isEmpty == false`.

**Tests added:** `dashboardSectionsCollapseForOpenTripsOnly` verifies that a user with only open trips produces empty active, nearby, planned, and closed groups — confirming the grouping logic that drives section visibility.

### 2026-08-23: Issue #76 — First-Run Welcome Guide

**What changed:** New users opened the app to an empty dashboard with no explanation of the lifecycle model, the Open/Planned/Active/Closed distinction, or the Apple Intelligence requirement for AI-drafted itineraries. Added a `WelcomeGuideView` sheet that appears exactly once on first launch, presenting three concise feature rows: Open trips, setting exact dates to move to Planned, and on-device AI generation. The sheet is gated by `@AppStorage("didShowFirstRunGuide")` — set to `true` on dismiss. The guide is suppressed during UI test runs (`TRIP_PLANNER_UI_TEST_SCENARIO` env var present) so existing test scenarios are unaffected.

**Tests added:** `firstRunGuideFlagPersistsThroughUserDefaults` verifies the `UserDefaults` key round-trips correctly: absent by default, set to `true` after the guide is dismissed, and cleanly removable.

### 2026-08-23: Issue #75 — Gate Lifecycle Migration Behind AppStorage Flag

**What changed:** `normalizeMigratedLifecycles()` was called inside `.task {}` in `DashboardView`, which runs every time the view appears — causing unnecessary SwiftData writes on every navigation. Added `@AppStorage("didRunLifecycleMigration_v1") private var didRunLifecycleMigration = false` and a wrapper `normalizeMigratedLifecyclesIfNeeded()` that returns early if the flag is already set. `.task` now calls the wrapper. The flag persists across launches so the migration runs exactly once per install.

**Tests added:** `lifecycleMigrationNormalizationIsIdempotent` verifies that calling `TripLifecycleService.normalizeMigratedLifecycle` twice on the same trip leaves status and exact date unchanged — proving the migration is safe to re-run even if the AppStorage flag fails to persist.

### 2026-08-23: Issue #74 — Remove Legacy TravelSettings from SwiftData Container

**What changed:** `TravelSettings.self` was still registered in the SwiftData model container even though all user preferences migrated to `@AppStorage` (issue #7). Since this is the first App Store submission (no existing users), the removal is safe without a migration path. Changes: removed `TravelSettings.self` from `Trip_PlannerApp.swift` container, removed `seedSettingsIfNeeded` from `TripSeedService` (which was the only thing creating `TravelSettings` rows), removed the `TravelSettings` delete from `resetPersistentModels`, and deleted `TravelSettingsStore.swift` (no longer called). `TravelSettings.swift` is retained — it still provides static constants (`defaultDurationDays`, `defaultWindowLengthDays`, `defaultNearYouDistanceKilometers`) used by views.

**Tests removed:** `customInterestsPersistThroughSwiftData` (tested legacy SwiftData persistence now superseded by `@AppStorage`) and `travelSettingsStoreReusesPersistedSettingsRow` (tested the deleted store). Updated `makeContainer`, `tripsSettingsAndReviewedPlansPersist`, and both seeding tests to remove `TravelSettings` schema and assertions.

### 2026-08-23: Issue #73 — Replace assertionFailure in Seeding Error Handler

**What changed:** `ContentView` caught seeding errors with `assertionFailure`, which crashes in debug and silently swallows errors in release builds. Replaced with an explicit `#if DEBUG` block: debug builds still crash to surface bugs during development, while release builds print a console message so the failure is visible without crashing the user's session. A comment documents that seeding is defensive and short-circuits on subsequent launches.

**Tests added:** `seedingIsIdempotentAndDoesNotThrow` calls `seedIfNeeded` twice on the same store and asserts it neither throws nor creates duplicate settings rows — validating the short-circuit claim in the comment.

### 2026-08-23: Issue #72 — Support Email Opens Mail Composer

**What changed:** The support email in Settings was rendered as non-interactive `LabeledContent`, requiring users to manually copy the address. Replaced it with a `Link` using a `mailto:` URL, matching the existing Privacy Policy link pattern. The email now opens the system mail composer on tap.

**Tests added:** Unit test `contactEmailFormsValidMailtoURL` verifies the contact email produces a valid `mailto:` URL with the correct scheme. UI test `testSettingsSupportEmailIsATappableLink` opens the Settings tab, scrolls to the Support section, and confirms the email address is a tappable button element.

### 2026-08-22: Issue #71 — Verify NSLocationWhenInUseUsageDescription in Info.plist

**Finding:** The code review flagged a missing `Info.plist` file, but no separate file is needed. Xcode 13+ embeds `Info.plist` keys directly in the build target settings via `INFOPLIST_KEY_` prefixes in `project.pbxproj`. `INFOPLIST_KEY_NSLocationWhenInUseUsageDescription` is present in both Debug and Release configurations and its value matches `AppConstants.locationUsageDescription` exactly.

**Action:** No code change was required. Added a unit test `infoPlistDeclaresLocationWhenInUseDescription` that reads the key from `Bundle.main` at runtime and asserts it matches the constant, ensuring the key can never silently go missing in a future Xcode migration.

### 2026-08-22: Issue #70 — Privacy Policy and Contact Email

**What changed:** Updated the support contact email in `AppInfoProvider.swift` from the placeholder `support@baldtraveler.com` to the real address `dave@bald-traveler.com`. Created `PrivacyPolicy.md` at the repo root covering location use (Near You feature, not stored), SwiftData local-only storage, on-device AI processing, Apple Maps usage, and data deletion. The privacy URL (`https://baldtraveler.com/privacy`) will be confirmed once the policy is published and live. A unit test `appInfoProviderDefaultsUseCorrectContactEmail` pins both the email and the non-empty privacy URL to prevent silent regressions.

**Live URL:** `https://bald-traveler.com/the-bald-travelers-trip-planner-privacy-policy/` — confirmed and set in `AppInfoProvider.swift`. This same URL must be entered in App Store Connect under App Information → Privacy Policy URL before submission.

### 2026-08-22: Issue #69 — Rename "Generated Draft Context" Section to User-Friendly Copy

**What changed:** The New Trip form had a section labeled "Generated Draft Context" with helper text referencing "Apple Intelligence" by name. Both were developer-facing language that leaked into the production UI.

**Fix:** Renamed the section header from `"Generated Draft Context"` to `"Trip Notes"` in `NewTripView.swift`. Replaced the Apple Intelligence–specific helper text with neutral copy: `"Optional notes or a theme that can be used to help generate a trip plan draft."` This language works regardless of whether on-device AI is available on the user's device.

**Tests added:**
- UI test `testNewTripSheetShowsTripNotesNotDeveloperSectionName` — opens the New Trip sheet from an empty dashboard and asserts "Trip Notes" is visible and "Generated Draft Context" is absent.
- Unit test `tripNotesFieldIsOptional` — documents that the Trip Notes field is optional by verifying a trip can be created with an empty highlight and that no internal strings like "Generated Draft Context" or "Apple Intelligence" appear in the trip data.

### 2026-08-23: Issue #96 — Cancelled Trips Cannot Be Deleted

**Problem:** Once a trip moves to Closed status (cancelled or completed), there was no way to remove it. Cancelled trips in particular clutter the Closed Trips section with no useful path forward.

**Fix:** Added a "Delete Trip" destructive button to `LifecycleSection` in `TripDetailView.swift`, shown only when `trip.status == .closed`. The button follows the existing `pendingAction` / `LifecycleConfirmation` / `confirmationDialog` pattern. A new `.delete` case was added to the `LifecycleConfirmation` enum with a descriptive message that names the trip and warns this cannot be undone. On confirmation, deletion reuses the existing `discardGeneratedTrip()` logic (which removes both the `Trip` and all associated `ReviewedTripPlan` rows from SwiftData) and then calls `dismiss()` to close the detail view.

**Architecture note:** Deletion required a `deleteTrip: () -> Void` callback on `LifecycleSection` so the sub-view could trigger model-context work owned by its parent `TripDetailView`. This keeps SwiftData access in the view that has `@Environment(\.modelContext)`, avoiding environment injection into the private struct.

**Tests added:** Unit test `deletingClosedTripRemovesTripAndAssociatedPlans` creates a closed trip with a reviewed plan, deletes both using the same fetch-and-delete pattern as `discardGeneratedTrip()`, and confirms both SwiftData tables are empty after the save.

### 2026-08-23: Issue #79 — Remove Legacy phoneNumber and pointOfInterestCategoryName from ItineraryItem

**Problem:** `ItineraryItem` carried two raw string fields (`phoneNumber`, `pointOfInterestCategoryName`) from its original implementation, predating the richer `PlaceDetailValue` system (`placePhoneNumber`, `placeCategory`) that tracks source and timestamp. The display properties `displayPhoneNumber` and `displayPlaceCategory` fell back through both layers, creating confusing precedence logic and two sources of truth for the same data.

**Fix:** Removed the two properties from `ItineraryItem`, `EditableItineraryItem` (in `TripDetailView`), and all call sites. Added a custom `encode(to:)` so new data no longer writes the legacy keys. Kept the `CodingKeys` cases and added migration logic in `init(from:)`: if `placePhoneNumber` / `placeCategory` are absent in persisted JSON but the old string keys are present, the values are promoted to `PlaceDetailValue` with `source: .provider` on first decode — no data loss. `displayPhoneNumber` and `displayPlaceCategory` now delegate directly to the `PlaceDetailValue` fields.

**Tests added:**
- Updated `reviewedItineraryItemsPreserveSelectedPlaceMetadata` to use `placePhoneNumber`/`placeCategory` `PlaceDetailValue`s and assert on those fields.
- `legacyItineraryFieldsMigrateOnDecode` — round-trips a JSON payload containing only `phoneNumber` and `pointOfInterestCategoryName`, verifies migration produces the correct `PlaceDetailValue`s, and confirms re-encoded JSON no longer contains the legacy keys.

### 2026-08-23: Issue #80 — Fix Silent try? Error Swallowing in SwiftData Saves

**Problem:** Every `modelContext.save()` call across `TripDetailView` and `DashboardView` used `try?`, silently discarding any persistence error. If SwiftData failed to write, the app gave no indication — the user would see no error, believe the action succeeded, and later find their change was never saved.

**Fix:** Replaced all `try?` saves with explicit `do/catch` blocks. The handling strategy depends on the call site:

- **User-initiated saves** (trip save, itinerary item completion, trip deletion): catch sets a `@State private var persistenceErrorMessage: String?` which drives an `.alert("Changes Not Saved", ...)` shown to the user. Both `TripDetailView` and `DashboardView` have this alert.
- **Background/maintenance saves** (trip discard, post-refresh save, lifecycle migration): catch calls `assertionFailure(...)`, which crashes in debug builds to surface bugs during development and is a no-op in optimized release builds — acceptable because these saves are never user-triggered and a release failure is non-destructive.

**Sites changed:** `discardGeneratedTrip()`, `refreshPlaceDetails()`, and `updateItineraryItemCompletionState()` in `TripDetailView`; `saveGeneratedTrip()`, `normalizeMigratedLifecycles()`, and `deleteTrip(byID:)` in `DashboardView`.

### 2026-08-23: Issue #82 — Window Date Display String Uses Raw Dash with No Spacing

**Problem:** `windowDisplayString` and `exactDateDisplayString` on `Trip` concatenated two `.abbreviated` date strings with a bare hyphen (`-`) and no spaces, producing output like `"Jan 1, 2026-Jan 15, 2026"`. This is typographically incorrect for a date range and hard to scan, especially when month names are long.

**Fix:** Replaced both string-interpolation constructions with `DateIntervalFormatter`. A single shared `private static let dateIntervalFormatter` instance (`.dateStyle = .medium`, `.timeStyle = .none`) is reused across calls. `DateIntervalFormatter` automatically inserts the locale-appropriate separator, elides the year when both dates share the same year, and adapts output for the user's region — all behaviors that manual string building cannot match without significant custom logic.

**Tests added:** `dateDisplayStringsUseLocaleIntervalSeparator` — creates a trip, asserts neither `windowDisplayString` nor `exactDateDisplayString` contain a raw hyphen character, and confirms both return non-empty, non-"Flexible" strings.

### 2026-08-23: Issue #81 — Split TripDetailView.swift into Focused Sub-Files

**Problem:** `TripDetailView.swift` had grown to 2068 lines containing the root view, hero, facts grid, lifecycle controls, saved plan section, AI draft section, itinerary display, edit sheets, and all associated helper types. Any feature touching itinerary display, lifecycle, or plan generation required navigating the entire file, and parallel changes on the same feature produced merge conflicts in the same file.

**Fix:** Split the file along its natural component boundaries into six focused files under the same `Views/` folder. No behavior changed — pure structural refactor.

| File | Contents |
|------|----------|
| `TripDetailView.swift` | Root `TripDetailView` struct and its private methods (~280 lines) |
| `TripDetailHero.swift` | `DetailHero`, `TripFactsGrid`, `TripFact` |
| `TripDetailLifecycleSection.swift` | `LifecycleSection`, `LifecycleConfirmation` |
| `TripDetailSavedPlanSection.swift` | `SavedPlanSection` |
| `TripDetailGeneratedPlanSection.swift` | `GeneratedPlanSection`, `InterestSummary`, `GeneratedDraftPreview`, `GeneratedDraftItemRow` |
| `TripDetailItinerarySection.swift` | `ItinerarySection`, `ItineraryItemRow`, `CompletionAction`, `PlaceDetailsGrid`, `ItineraryItem.displayHoursWithTimeZone` |
| `TripDetailEditSheets.swift` | `EditableTripPlan`, `EditableItineraryItem`, `EditableItineraryItemSection`, `ItineraryItemEditSheet`, `GeneratedPlanReviewSheet` |

**Visibility changes:** Types that needed to cross file boundaries had `private` removed to become module-internal (`internal`). Types that are only used within their new file kept `private`. `EditableItineraryItemSection`, helper row types, and `LifecycleConfirmation` all stayed private within their respective files.

## Engineer's Wisdom

Start with the smallest honest architecture. The app does not need a maze of folders before it has real behavior, but it does need clear boundaries once features arrive.

Let tests follow risk. Budget calculations and date grouping deserve unit tests. QR sharing, save workflows, and collaboration permissions deserve UI or integration-style coverage.

Treat generated plans as drafts, not truth. If Foundation Models create itinerary suggestions later, the app should make review and editing first-class, because travel plans are personal and mistakes are expensive.

Respect framework freshness. Liquid Glass and FoundationModels are new enough that memory is a shaky source. Use current Apple documentation before implementing those APIs.

## If I Were Starting Over...

I would still start with SwiftUI, Swift Testing, and a clean issue backlog. The one thing I would add early is a thin domain model layer before the UI gets busy. Even a modest `Trip` model and a small persistence boundary can keep the first real screens from turning into a pile of temporary state.

I would also make the first feature boring on purpose: model and save a trip. Once that works, everything else has a place to attach: itinerary items, budgets, diary entries, generated plans, and sharing.
