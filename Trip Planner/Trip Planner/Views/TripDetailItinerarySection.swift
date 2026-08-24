import SwiftUI
import UIKit

struct ItinerarySection: View {
    let trip: Trip
    let items: [ItineraryItem]
    let refreshItem: (ItineraryItem) -> Void
    let editItem: (ItineraryItem) -> Void
    let updateCompletionState: (ItineraryItem, ItineraryItemCompletionState, Date) -> Void

    var body: some View {
        GlassPanel {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Itinerary")
                        .font(.headline)
                        .fontDesign(.rounded)

                    if trip.usesCompletionProgress && trip.skippedActionableItemCount > 0 {
                        Text("Skipped items stay in the total count and do not count as done.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                if items.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Label(trip.usesCompletionProgress ? "No actionable itinerary items yet" : "No itinerary items yet", systemImage: "list.bullet.clipboard")
                            .foregroundStyle(.secondary)

                        if trip.usesCompletionProgress {
                            Text("Add itinerary items to track trip completion.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(items) { item in
                            ItineraryItemRow(
                                trip: trip,
                                item: item,
                                refreshItem: refreshItem,
                                editItem: editItem,
                                updateCompletionState: updateCompletionState
                            )
                        }
                    }
                }
            }
        }
    }
}

private struct ItineraryItemRow: View {
    let trip: Trip
    let item: ItineraryItem
    let refreshItem: (ItineraryItem) -> Void
    let editItem: (ItineraryItem) -> Void
    let updateCompletionState: (ItineraryItem, ItineraryItemCompletionState, Date) -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: item.category.systemImage)
                .font(.headline)
                .foregroundStyle(.white)
                .frame(width: 34, height: 34)
                .background(stateTint, in: .circle)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(item.name)
                        .font(.subheadline.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 8)

                    Text(item.dayDisplayString)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 8) {
                    Text(item.category.displayName)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .glassEffect(.regular.tint(.teal.opacity(0.14)), in: .capsule)

                    if item.hasCoordinate {
                        Label("Exact", systemImage: "mappin.and.ellipse")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Label("Search", systemImage: "magnifyingglass")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if trip.usesCompletionProgress {
                        Label(item.completionState.displayName, systemImage: item.completionState.systemImage)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(stateTint)
                    }
                }

                if item.notesOrAddress.isEmpty == false {
                    Text(item.notesOrAddress)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if item.hasPlaceDetails {
                    PlaceDetailsGrid(item: item)
                }

                LazyVGrid(columns: actionColumns, alignment: .leading, spacing: 8) {
                    if trip.status == .active {
                        ForEach(completionActions, id: \.state) { action in
                            Button(action.title, systemImage: action.systemImage) {
                                updateCompletionState(item, action.state, .now)
                            }
                            .buttonStyle(.glass)
                            .tint(action.tint)
                            .accessibilityHint(action.accessibilityHint)
                        }
                    }

                    Button {
                        AppleMapsDirectionsService.openDirections(for: item, in: trip)
                    } label: {
                        actionLabel("Directions", systemImage: "arrow.triangle.turn.up.right.diamond.fill")
                    }
                    .buttonStyle(.glass)
                    .accessibilityLabel(item.directionsAccessibilityLabel)
                    .accessibilityHint("Opens driving directions in Apple Maps")

                    if let websiteURL = validatedWebsiteURL {
                        Button {
                            UIApplication.shared.open(websiteURL)
                        } label: {
                            actionLabel("Website", systemImage: "safari.fill")
                        }
                        .buttonStyle(.glass)
                        .accessibilityLabel("Open website for \(item.name)")
                    }

                    if let phoneURL = validatedPhoneURL {
                        Button {
                            UIApplication.shared.open(phoneURL)
                        } label: {
                            actionLabel("Call", systemImage: "phone.fill")
                        }
                        .buttonStyle(.glass)
                        .accessibilityLabel("Call \(item.name)")
                    }

                    Button {
                        refreshItem(item)
                    } label: {
                        actionLabel("Refresh", systemImage: "arrow.clockwise")
                    }
                    .buttonStyle(.glass)
                    .accessibilityLabel("Refresh place details for \(item.name)")
                }
            }
        }
        .padding(12)
        .contentShape(.rect)
        .onTapGesture {
            editItem(item)
        }
        .glassEffect(.regular.tint(.teal.opacity(0.08)), in: .rect(cornerRadius: 16))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(item.name), \(item.dayDisplayString), \(item.category.displayName), \(item.completionStateAccessibilityLabel)")
        .accessibilityHint("Opens an editable itinerary item view")
    }

    private var actionColumns: [GridItem] {
        [
            GridItem(.adaptive(minimum: 132), spacing: 8)
        ]
    }

    private func actionLabel(_ title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .frame(maxWidth: .infinity)
    }

    private var stateTint: Color {
        switch item.completionState {
        case .planned:
            return .teal
        case .completed:
            return .green
        case .skipped:
            return .orange
        }
    }

    private var completionActions: [CompletionAction] {
        switch item.completionState {
        case .planned:
            return [
                CompletionAction(title: "Done", systemImage: "checkmark.circle.fill", state: .completed, tint: .green, accessibilityHint: "Marks this item done now"),
                CompletionAction(title: "Skip", systemImage: "forward.circle.fill", state: .skipped, tint: .orange, accessibilityHint: "Marks this item skipped without counting it as done")
            ]
        case .completed, .skipped:
            return [
                CompletionAction(title: "Undo", systemImage: "arrow.uturn.backward.circle.fill", state: .planned, tint: .teal, accessibilityHint: "Returns this item to planned")
            ]
        }
    }

    private var validatedWebsiteURL: URL? {
        let rawValue = item.displayWebsite.trimmingCharacters(in: .whitespacesAndNewlines)
        guard rawValue.isEmpty == false,
              var components = URLComponents(string: rawValue)
        else {
            return nil
        }

        if components.scheme == nil {
            components.scheme = "https"
        }

        guard let scheme = components.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              components.host?.isEmpty == false
        else {
            return nil
        }

        return components.url
    }

    private var validatedPhoneURL: URL? {
        let digits = item.displayPhoneNumber.filter(\.isNumber)
        guard digits.count >= 7 else { return nil }
        return URL(string: "tel://\(digits)")
    }
}

private struct CompletionAction {
    let title: String
    let systemImage: String
    let state: ItineraryItemCompletionState
    let tint: Color
    let accessibilityHint: String
}

private struct PlaceDetailsGrid: View {
    let item: ItineraryItem

    private var details: [(title: String, value: String, source: PlaceDetailSource?)] {
        [
            ("Address", item.displayAddress, item.placeAddress?.source),
            ("Phone", item.displayPhoneNumber, item.placePhoneNumber?.source),
            ("Website", item.displayWebsite, item.placeWebsite?.source),
            ("Hours", item.displayHoursWithTimeZone, item.placeHours?.source),
            ("Cost", item.displayCost, item.placeCost?.source),
            ("Attribution", item.placeAttribution?.value ?? "", item.placeAttribution?.source)
        ]
        .filter { $0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(details, id: \.title) { detail in
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(detail.title)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        if let source = detail.source {
                            Text(source == .provider ? "Provider" : "Manual")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(source == .provider ? .teal : .orange)
                        }
                    }

                    Text(detail.value)
                        .font(.callout)
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.top, 4)
    }
}

private extension ItineraryItem {
    var displayHoursWithTimeZone: String {
        guard displayHours.isEmpty == false else { return "" }

        if let placeTimeZone {
            return "\(displayHours) (\(placeTimeZone.identifier))"
        }

        return displayHours
    }
}
