import Foundation

enum PlaceDetailSource: String, Codable, Hashable, Sendable {
    case provider
    case user
}

nonisolated struct PlaceDetailValue: Codable, Hashable, Sendable {
    var value: String
    var source: PlaceDetailSource
    var updatedAt: Date

    init(value: String, source: PlaceDetailSource, updatedAt: Date = .now) {
        self.value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        self.source = source
        self.updatedAt = updatedAt
    }
}

nonisolated struct ItineraryItem: Codable, Hashable, Identifiable, Sendable {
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

    init(
        id: UUID = UUID(),
        name: String,
        notesOrAddress: String = "",
        category: ItineraryItemCategory,
        dayNumber: Int,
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

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case notesOrAddress
        case category
        case dayNumber
        case latitude
        case longitude
        case mapItemIdentifier
        // Legacy keys retained for decoding persisted data; values are migrated into placePhoneNumber/placeCategory
        case phoneNumber
        case pointOfInterestCategoryName
        case placeAddress
        case placePhoneNumber
        case placeWebsite
        case placeCategory
        case placeHours
        case placeCost
        case placeTimeZoneIdentifier
        case placeAttribution
        case completionState
        case completedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        let legacyPhone = try container.decodeIfPresent(String.self, forKey: .phoneNumber)
        let legacyCategory = try container.decodeIfPresent(String.self, forKey: .pointOfInterestCategoryName)

        var placePhone = try container.decodeIfPresent(PlaceDetailValue.self, forKey: .placePhoneNumber)
        var placeCat = try container.decodeIfPresent(PlaceDetailValue.self, forKey: .placeCategory)

        if placePhone == nil, let phone = legacyPhone?.trimmingCharacters(in: .whitespacesAndNewlines), !phone.isEmpty {
            placePhone = PlaceDetailValue(value: phone, source: .provider)
        }
        if placeCat == nil, let cat = legacyCategory?.trimmingCharacters(in: .whitespacesAndNewlines), !cat.isEmpty {
            placeCat = PlaceDetailValue(value: cat, source: .provider)
        }

        self.init(
            id: try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID(),
            name: try container.decode(String.self, forKey: .name),
            notesOrAddress: try container.decodeIfPresent(String.self, forKey: .notesOrAddress) ?? "",
            category: try container.decode(ItineraryItemCategory.self, forKey: .category),
            dayNumber: try container.decodeIfPresent(Int.self, forKey: .dayNumber) ?? 1,
            latitude: try container.decodeIfPresent(Double.self, forKey: .latitude),
            longitude: try container.decodeIfPresent(Double.self, forKey: .longitude),
            mapItemIdentifier: try container.decodeIfPresent(String.self, forKey: .mapItemIdentifier),
            placeAddress: try container.decodeIfPresent(PlaceDetailValue.self, forKey: .placeAddress),
            placePhoneNumber: placePhone,
            placeWebsite: try container.decodeIfPresent(PlaceDetailValue.self, forKey: .placeWebsite),
            placeCategory: placeCat,
            placeHours: try container.decodeIfPresent(PlaceDetailValue.self, forKey: .placeHours),
            placeCost: try container.decodeIfPresent(PlaceDetailValue.self, forKey: .placeCost),
            placeTimeZoneIdentifier: try container.decodeIfPresent(String.self, forKey: .placeTimeZoneIdentifier),
            placeAttribution: try container.decodeIfPresent(PlaceDetailValue.self, forKey: .placeAttribution),
            completionState: try container.decodeIfPresent(ItineraryItemCompletionState.self, forKey: .completionState) ?? .planned,
            completedAt: try container.decodeIfPresent(Date.self, forKey: .completedAt)
        )
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(notesOrAddress, forKey: .notesOrAddress)
        try container.encode(category, forKey: .category)
        try container.encode(dayNumber, forKey: .dayNumber)
        try container.encodeIfPresent(latitude, forKey: .latitude)
        try container.encodeIfPresent(longitude, forKey: .longitude)
        try container.encodeIfPresent(mapItemIdentifier, forKey: .mapItemIdentifier)
        try container.encodeIfPresent(placeAddress, forKey: .placeAddress)
        try container.encodeIfPresent(placePhoneNumber, forKey: .placePhoneNumber)
        try container.encodeIfPresent(placeWebsite, forKey: .placeWebsite)
        try container.encodeIfPresent(placeCategory, forKey: .placeCategory)
        try container.encodeIfPresent(placeHours, forKey: .placeHours)
        try container.encodeIfPresent(placeCost, forKey: .placeCost)
        try container.encodeIfPresent(placeTimeZoneIdentifier, forKey: .placeTimeZoneIdentifier)
        try container.encodeIfPresent(placeAttribution, forKey: .placeAttribution)
        try container.encode(completionState, forKey: .completionState)
        try container.encodeIfPresent(completedAt, forKey: .completedAt)
    }

    var hasCoordinate: Bool {
        latitude != nil && longitude != nil
    }

    var isDepartureEvent: Bool {
        category == .transit && name.localizedCaseInsensitiveContains("departure")
    }

    var dayDisplayString: String {
        "Day \(dayNumber)"
    }

    var directionsAccessibilityLabel: String {
        "Directions to \(name)"
    }

    var displayAddress: String {
        placeAddress?.value.isEmpty == false ? placeAddress?.value ?? notesOrAddress : notesOrAddress
    }

    var displayPhoneNumber: String {
        placePhoneNumber?.value ?? ""
    }

    var displayWebsite: String {
        placeWebsite?.value ?? ""
    }

    var displayPlaceCategory: String {
        placeCategory?.value ?? ""
    }

    var displayHours: String {
        placeHours?.value ?? ""
    }

    var displayCost: String {
        placeCost?.value ?? ""
    }

    var placeTimeZone: TimeZone? {
        guard let placeTimeZoneIdentifier else { return nil }
        return TimeZone(identifier: placeTimeZoneIdentifier)
    }

    var hasPlaceDetails: Bool {
        [
            displayAddress,
            displayPhoneNumber,
            displayWebsite,
            displayPlaceCategory,
            displayHours,
            displayCost
        ]
        .contains { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false }
    }

    var isCompleted: Bool {
        completionState == .completed
    }

    var isSkipped: Bool {
        completionState == .skipped
    }

    var completionStateAccessibilityLabel: String {
        switch completionState {
        case .planned:
            return "Planned"
        case .completed:
            if let completedAt {
                return "Done \(completedAt.formatted(date: .abbreviated, time: .shortened))"
            }
            return "Done"
        case .skipped:
            return "Skipped"
        }
    }

    mutating func markCompleted(at date: Date = .now) {
        completionState = .completed
        completedAt = date
    }

    mutating func markSkipped() {
        completionState = .skipped
        completedAt = nil
    }

    mutating func markPlanned() {
        completionState = .planned
        completedAt = nil
    }

    func searchableDestination(in trip: Trip) -> String {
        [name, notesOrAddress, trip.location]
            .filter { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false }
            .joined(separator: ", ")
    }
}
