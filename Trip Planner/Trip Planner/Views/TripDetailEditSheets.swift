import CoreLocation
import SwiftUI

struct EditableTripPlan {
    var title: String
    var overview: String
    var items: [EditableItineraryItem]

    nonisolated init(
        title: String = "",
        overview: String = "",
        items: [EditableItineraryItem] = []
    ) {
        self.title = title
        self.overview = overview
        self.items = items
    }

    nonisolated init(draft: TripPlanDraft) {
        self.init(
            title: draft.title,
            overview: draft.overview,
            items: draft.items.map { EditableItineraryItem(item: $0) }
        )
    }

    var hasValidTitle: Bool {
        title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }

    var hasNamedItem: Bool {
        items.contains { $0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false }
    }

    var canSave: Bool {
        hasValidTitle && hasNamedItem
    }

    var itineraryItems: [ItineraryItem] {
        items.map(\.itineraryItem)
    }
}

struct EditableItineraryItem: Identifiable {
    var id: UUID
    var name: String
    var notesOrAddress: String
    var category: ItineraryItemCategory
    var dayNumber: Int
    var latitude: Double?
    var longitude: Double?
    var mapItemIdentifier: String?
    var placeAddress: PlaceDetailValue?
    var placePhoneNumber: PlaceDetailValue?
    var placeWebsite: PlaceDetailValue?
    var placeCategory: PlaceDetailValue?
    var placeHours: PlaceDetailValue?
    var placeCost: PlaceDetailValue?
    var placeTimeZoneIdentifier: String?
    var placeAttribution: PlaceDetailValue?
    var completionState: ItineraryItemCompletionState
    var completedAt: Date?

    nonisolated init(
        id: UUID = UUID(),
        name: String = "",
        notesOrAddress: String = "",
        category: ItineraryItemCategory = .activity,
        dayNumber: Int = 1,
        latitude: Double? = nil,
        longitude: Double? = nil,
        mapItemIdentifier: String? = nil,
        placeAddress: PlaceDetailValue? = nil,
        placePhoneNumber: PlaceDetailValue? = nil,
        placeWebsite: PlaceDetailValue? = nil,
        placeCategory: PlaceDetailValue? = nil,
        placeHours: PlaceDetailValue? = nil,
        placeCost: PlaceDetailValue? = nil,
        placeTimeZoneIdentifier: String? = nil,
        placeAttribution: PlaceDetailValue? = nil,
        completionState: ItineraryItemCompletionState = .planned,
        completedAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.notesOrAddress = notesOrAddress
        self.category = category
        self.dayNumber = max(1, dayNumber)
        self.latitude = latitude
        self.longitude = longitude
        self.mapItemIdentifier = mapItemIdentifier
        self.placeAddress = placeAddress
        self.placePhoneNumber = placePhoneNumber
        self.placeWebsite = placeWebsite
        self.placeCategory = placeCategory
        self.placeHours = placeHours
        self.placeCost = placeCost
        self.placeTimeZoneIdentifier = placeTimeZoneIdentifier
        self.placeAttribution = placeAttribution
        self.completionState = completionState
        self.completedAt = completionState == .completed ? completedAt : nil
    }

    nonisolated init(item: ItineraryItem) {
        self.init(
            id: item.id,
            name: item.name,
            notesOrAddress: item.notesOrAddress,
            category: item.category,
            dayNumber: item.dayNumber,
            latitude: item.latitude,
            longitude: item.longitude,
            mapItemIdentifier: item.mapItemIdentifier,
            placeAddress: item.placeAddress,
            placePhoneNumber: item.placePhoneNumber,
            placeWebsite: item.placeWebsite,
            placeCategory: item.placeCategory,
            placeHours: item.placeHours,
            placeCost: item.placeCost,
            placeTimeZoneIdentifier: item.placeTimeZoneIdentifier,
            placeAttribution: item.placeAttribution,
            completionState: item.completionState,
            completedAt: item.completedAt
        )
    }

    var itineraryItem: ItineraryItem {
        ItineraryItem(
            id: id,
            name: name,
            notesOrAddress: notesOrAddress,
            category: category,
            dayNumber: dayNumber,
            latitude: latitude,
            longitude: longitude,
            mapItemIdentifier: mapItemIdentifier,
            placeAddress: normalizedDetail(placeAddress, fallback: notesOrAddress, source: .user),
            placePhoneNumber: normalizedDetail(placePhoneNumber, fallback: nil, source: .user),
            placeWebsite: normalizedDetail(placeWebsite, fallback: nil, source: .user),
            placeCategory: normalizedDetail(placeCategory, fallback: nil, source: .user),
            placeHours: normalizedDetail(placeHours, fallback: nil, source: .user),
            placeCost: normalizedDetail(placeCost, fallback: nil, source: .user),
            placeTimeZoneIdentifier: placeTimeZoneIdentifier,
            placeAttribution: placeAttribution,
            completionState: completionState,
            completedAt: completionState == .completed ? completedAt ?? .now : nil
        )
    }

    private func normalizedDetail(
        _ detail: PlaceDetailValue?,
        fallback: String?,
        source: PlaceDetailSource
    ) -> PlaceDetailValue? {
        if let detail,
           detail.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false {
            return detail
        }

        guard let fallback = fallback?.trimmingCharacters(in: .whitespacesAndNewlines),
              fallback.isEmpty == false
        else {
            return nil
        }

        return PlaceDetailValue(value: fallback, source: source)
    }

    mutating func setPlaceDetail(
        _ keyPath: WritableKeyPath<EditableItineraryItem, PlaceDetailValue?>,
        value: String,
        source: PlaceDetailSource
    ) {
        let normalized = value.trimmingCharacters(in: .whitespacesAndNewlines)
        self[keyPath: keyPath] = normalized.isEmpty ? nil : PlaceDetailValue(value: normalized, source: source)
    }
}

struct ItineraryItemEditSheet: View {
    @Environment(\.dismiss) private var dismiss

    let trip: Trip
    let userLocation: CLLocation?
    let nearYouDistanceKilometers: Double
    let saveItem: (EditableItineraryItem) throws -> Void

    @State private var item: EditableItineraryItem
    @State private var saveErrorMessage: String?

    init(
        trip: Trip,
        item: EditableItineraryItem,
        userLocation: CLLocation?,
        nearYouDistanceKilometers: Double,
        saveItem: @escaping (EditableItineraryItem) throws -> Void
    ) {
        self.trip = trip
        self.userLocation = userLocation
        self.nearYouDistanceKilometers = nearYouDistanceKilometers
        self.saveItem = saveItem
        _item = State(initialValue: item)
    }

    private var canSave: Bool {
        item.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }

    private var isShowingSaveError: Binding<Bool> {
        Binding {
            saveErrorMessage != nil
        } set: { isPresented in
            if isPresented == false {
                saveErrorMessage = nil
            }
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    EditableItineraryItemSection(
                        trip: trip,
                        item: $item,
                        userLocation: userLocation,
                        nearYouDistanceKilometers: nearYouDistanceKilometers
                    )
                } header: {
                    Text("Item")
                } footer: {
                    Text("Save updates this itinerary item on the trip.")
                }

                if trip.status == .active {
                    Section {
                        Picker("Status", selection: completionStateBinding) {
                            ForEach(ItineraryItemCompletionState.allCases) { state in
                                Label(state.displayName, systemImage: state.systemImage)
                                    .tag(state)
                            }
                        }

                        if item.completionState == .completed {
                            DatePicker("Done at", selection: completionDateBinding, displayedComponents: [.date, .hourAndMinute])
                        }

                        if item.completionState == .skipped {
                            Label("Skipped items stay in the total count and do not count as done.", systemImage: "info.circle")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } header: {
                        Text("Trip Completion")
                    }
                } else if trip.status == .closed && item.completionState == .completed {
                    Section {
                        DatePicker("Done at", selection: completionDateBinding, displayedComponents: [.date, .hourAndMinute])
                    } header: {
                        Text("Trip Completion")
                    }
                }
            }
            .navigationTitle("Edit Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                    }
                    .disabled(canSave == false)
                }
            }
            .alert("Item Not Saved", isPresented: isShowingSaveError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(saveErrorMessage ?? "Review the item and try again.")
            }
        }
    }

    private func save() {
        do {
            try saveItem(item)
            dismiss()
        } catch {
            saveErrorMessage = "Trip Planner could not save this item. Try saving again."
        }
    }

    private var completionStateBinding: Binding<ItineraryItemCompletionState> {
        Binding {
            item.completionState
        } set: { newValue in
            item.completionState = newValue
            switch newValue {
            case .planned, .skipped:
                item.completedAt = nil
            case .completed:
                item.completedAt = item.completedAt ?? .now
            }
        }
    }

    private var completionDateBinding: Binding<Date> {
        Binding {
            item.completedAt ?? .now
        } set: { newValue in
            item.completionState = .completed
            item.completedAt = newValue
        }
    }
}

struct GeneratedPlanReviewSheet: View {
    @Environment(\.dismiss) private var dismiss

    let trip: Trip
    @Binding var plan: EditableTripPlan
    let userLocation: CLLocation?
    let nearYouDistanceKilometers: Double
    let savePlan: (EditableTripPlan) throws -> Void

    @State private var saveErrorMessage: String?
    @State private var pendingItem: EditableItineraryItem?

    private var isShowingSaveError: Binding<Bool> {
        Binding {
            saveErrorMessage != nil
        } set: { isPresented in
            if isPresented == false {
                saveErrorMessage = nil
            }
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Plan") {
                    TextField("Title", text: $plan.title)
                        .textInputAutocapitalization(.words)

                    TextField("Overview", text: $plan.overview, axis: .vertical)
                        .lineLimit(3...6)
                        .textInputAutocapitalization(.sentences)
                }

                Section {
                    ForEach($plan.items) { $item in
                        EditableItineraryItemSection(
                            trip: trip,
                            item: $item,
                            userLocation: userLocation,
                            nearYouDistanceKilometers: nearYouDistanceKilometers,
                            deleteItem: {
                                deleteItem(id: item.id)
                            }
                        )
                        .swipeActions(edge: .trailing) {
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                deleteItem(id: item.id)
                            }
                            .tint(.red)
                        }
                    }

                    if let pendingItemBinding {
                        EditableItineraryItemSection(
                            trip: trip,
                            item: pendingItemBinding,
                            userLocation: userLocation,
                            nearYouDistanceKilometers: nearYouDistanceKilometers,
                            confirmItem: confirmPendingItem,
                            deleteItem: cancelPendingItem
                        )
                        .swipeActions(edge: .trailing) {
                            Button("Discard", systemImage: "trash", role: .destructive) {
                                cancelPendingItem()
                            }
                            .tint(.red)
                        }
                    }

                    Button("Add Item", systemImage: "plus") {
                        addItem()
                    }
                    .disabled(pendingItem != nil)
                } header: {
                    Text("Items")
                } footer: {
                    Text("Save is available when the plan has a title and at least one named item.")
                }
            }
            .navigationTitle("Review Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                    }
                    .disabled(plan.canSave == false)
                }
            }
            .alert("Plan Not Saved", isPresented: isShowingSaveError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(saveErrorMessage ?? "Review the plan and try again.")
            }
        }
    }

    private var pendingItemBinding: Binding<EditableItineraryItem>? {
        guard pendingItem != nil else { return nil }

        return Binding {
            pendingItem ?? EditableItineraryItem()
        } set: { newValue in
            pendingItem = newValue
        }
    }

    private func addItem() {
        let nextDay = min(max(1, plan.items.last?.dayNumber ?? pendingItem?.dayNumber ?? 1), trip.durationDays)
        pendingItem = EditableItineraryItem(
            name: "",
            notesOrAddress: "",
            category: .activity,
            dayNumber: nextDay
        )
    }

    private func deleteItem(id: UUID) {
        plan.items.removeAll { $0.id == id }
    }

    private func confirmPendingItem() {
        guard let pendingItem,
              pendingItem.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
        else {
            return
        }

        plan.items.append(pendingItem)
        self.pendingItem = nil
    }

    private func cancelPendingItem() {
        pendingItem = nil
    }

    private func save() {
        do {
            try savePlan(plan)
            dismiss()
        } catch let error as ReviewedTripPlanStore.ValidationError {
            saveErrorMessage = error.localizedDescription
        } catch {
            saveErrorMessage = "Trip Planner could not save this reviewed plan. Try again."
        }
    }
}

private struct EditableItineraryItemSection: View {
    let trip: Trip
    let userLocation: CLLocation?
    let nearYouDistanceKilometers: Double
    @Binding var item: EditableItineraryItem
    var confirmItem: (() -> Void)?
    var deleteItem: (() -> Void)?

    @State private var placeQuery = ""
    @State private var placeSearch: ActivityPlaceSearchService

    init(
        trip: Trip,
        item: Binding<EditableItineraryItem>,
        userLocation: CLLocation?,
        nearYouDistanceKilometers: Double,
        confirmItem: (() -> Void)? = nil,
        deleteItem: (() -> Void)? = nil
    ) {
        self.trip = trip
        self.userLocation = userLocation
        self.nearYouDistanceKilometers = nearYouDistanceKilometers
        _item = item
        self.confirmItem = confirmItem
        self.deleteItem = deleteItem

        let destinationCoordinate: CLLocationCoordinate2D?
        if let latitude = trip.latitude,
           let longitude = trip.longitude {
            destinationCoordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        } else {
            destinationCoordinate = nil
        }

        _placeSearch = State(
            initialValue: ActivityPlaceSearchService(
                destination: trip.location,
                destinationCoordinate: destinationCoordinate,
                userLocation: userLocation,
                nearYouDistanceKilometers: nearYouDistanceKilometers
            )
        )
    }

    private var canConfirm: Bool {
        item.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(item.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "New Item" : item.name)
                    .font(.subheadline.weight(.semibold))

                Spacer()

                if let confirmItem {
                    Button("Confirm", systemImage: "checkmark.circle.fill") {
                        confirmItem()
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                    .foregroundStyle(.green)
                    .disabled(canConfirm == false)
                    .accessibilityLabel("Confirm item")
                    .accessibilityHint("Adds this item to the reviewed plan")
                }

                if let deleteItem {
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        deleteItem()
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Delete \(item.name.isEmpty ? "item" : item.name)")
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    TextField("Find a place near \(trip.location)", text: $placeQuery)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .onChange(of: placeQuery) {
                            placeSearch.updateQuery(placeQuery)
                        }

                    Button("Search", systemImage: "magnifyingglass") {
                        searchEnteredPlace()
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                    .disabled(placeQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityLabel("Search places")
                }

                if placeSearch.suggestions.isEmpty == false {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(placeSearch.suggestions) { suggestion in
                            Button {
                                selectPlace(suggestion)
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(suggestion.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)

                                    if suggestion.subtitle.isEmpty == false {
                                        Text(suggestion.subtitle)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(suggestion.displayText)
                            .accessibilityHint("Fills this itinerary item with this place")
                        }
                    }
                }

                if placeSearch.isResolvingPlace {
                    Label("Finding place details", systemImage: "location.magnifyingglass")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else if let errorMessage = placeSearch.errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.triangle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            TextField("Name", text: $item.name)
                .textInputAutocapitalization(.words)

            TextField("Notes or address", text: $item.notesOrAddress, axis: .vertical)
                .lineLimit(2...4)
                .textInputAutocapitalization(.sentences)

            TextField("Verified address", text: detailBinding(\.placeAddress))
                .textInputAutocapitalization(.words)

            TextField("Website", text: detailBinding(\.placeWebsite))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.URL)

            TextField("Phone", text: detailBinding(\.placePhoneNumber))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.phonePad)

            TextField("Hours", text: detailBinding(\.placeHours), axis: .vertical)
                .lineLimit(2...4)
                .textInputAutocapitalization(.sentences)

            TextField("Cost guidance", text: detailBinding(\.placeCost))
                .textInputAutocapitalization(.sentences)

            Picker("Category", selection: $item.category) {
                ForEach(ItineraryItemCategory.allCases) { category in
                    Label(category.displayName, systemImage: category.systemImage)
                        .tag(category)
                }
            }

            Stepper(value: dayBinding, in: 1...max(1, trip.durationDays), step: 1) {
                LabeledContent("Day", value: "Day \(item.dayNumber)")
            }

            if item.latitude != nil || item.longitude != nil {
                Label("Location coordinates will be kept for Maps directions.", systemImage: "mappin.and.ellipse")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Label("Directions will search this item with the trip destination.", systemImage: "magnifyingglass")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 6)
    }

    private func searchEnteredPlace() {
        Task {
            guard let suggestion = await placeSearch.searchEnteredPlace(placeQuery) else { return }
            applyPlaceSuggestion(suggestion)
        }
    }

    private func selectPlace(_ suggestion: ActivityPlaceSuggestion) {
        Task {
            let resolvedSuggestion = await placeSearch.resolvedSuggestion(for: suggestion)
            applyPlaceSuggestion(resolvedSuggestion)
        }
    }

    private func applyPlaceSuggestion(_ suggestion: ActivityPlaceSuggestion) {
        item.name = suggestion.title

        if suggestion.address.isEmpty == false {
            item.notesOrAddress = suggestion.address
        } else if suggestion.subtitle.isEmpty == false {
            item.notesOrAddress = suggestion.subtitle
        }

        item.latitude = suggestion.latitude
        item.longitude = suggestion.longitude
        item.mapItemIdentifier = suggestion.mapItemIdentifier
        item.placeTimeZoneIdentifier = suggestion.timeZoneIdentifier
        item.placeAttribution = PlaceDetailValue(value: "Apple Maps", source: .provider)
        item.setPlaceDetail(\.placeAddress, value: suggestion.address.isEmpty ? suggestion.subtitle : suggestion.address, source: .provider)
        item.setPlaceDetail(\.placePhoneNumber, value: suggestion.phoneNumber ?? "", source: .provider)
        item.setPlaceDetail(\.placeWebsite, value: suggestion.website ?? "", source: .provider)
        item.setPlaceDetail(\.placeCategory, value: suggestion.pointOfInterestCategoryName ?? "", source: .provider)
        item.category = category(for: suggestion.pointOfInterestCategoryName)
        placeQuery = suggestion.displayText
        placeSearch.clearSuggestions()
    }

    private func category(for pointOfInterestCategoryName: String?) -> ItineraryItemCategory {
        let normalized = pointOfInterestCategoryName?.lowercased() ?? ""

        if normalized.contains("restaurant") || normalized.contains("cafe") || normalized.contains("food") || normalized.contains("brewery") || normalized.contains("winery") {
            return .food
        }

        if normalized.contains("hotel") || normalized.contains("lodging") {
            return .stay
        }

        if normalized.contains("airport") || normalized.contains("parking") || normalized.contains("publictransport") {
            return .transit
        }

        return .activity
    }

    private func detailBinding(_ keyPath: WritableKeyPath<EditableItineraryItem, PlaceDetailValue?>) -> Binding<String> {
        Binding {
            item[keyPath: keyPath]?.value ?? ""
        } set: { newValue in
            item.setPlaceDetail(keyPath, value: newValue, source: .user)
        }
    }

    private var dayBinding: Binding<Int> {
        Binding {
            min(max(1, item.dayNumber), max(1, trip.durationDays))
        } set: { newValue in
            item.dayNumber = min(max(1, newValue), max(1, trip.durationDays))
        }
    }
}
