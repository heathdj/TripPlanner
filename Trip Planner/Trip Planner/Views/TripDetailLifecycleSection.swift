import SwiftUI

struct LifecycleSection: View {
    let trip: Trip
    @Binding var activationPromptStateData: String
    let saveTripChanges: () throws -> Void
    let deleteTrip: () -> Void

    @State private var exactStartDate: Date
    @State private var errorMessage: String?
    @State private var pendingAction: LifecycleConfirmation?
    @State private var proposedActivationDate = Date.now

    init(
        trip: Trip,
        activationPromptStateData: Binding<String>,
        saveTripChanges: @escaping () throws -> Void,
        deleteTrip: @escaping () -> Void
    ) {
        self.trip = trip
        _activationPromptStateData = activationPromptStateData
        self.saveTripChanges = saveTripChanges
        self.deleteTrip = deleteTrip
        _exactStartDate = State(initialValue: trip.exactStartDate ?? trip.windowStartDate)
    }

    private var canEditSchedule: Bool {
        trip.status == .open || trip.status == .planned
    }

    private var scheduleValidationMessage: String? {
        guard canEditSchedule else { return nil }

        do {
            _ = try TripLifecycleService.previewExactEndDate(for: trip, exactStartDate: exactStartDate)
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    private var scheduledEndDate: Date? {
        guard canEditSchedule else { return nil }
        return try? TripLifecycleService.previewExactEndDate(for: trip, exactStartDate: exactStartDate)
    }

    private var isActivationPromptSuppressed: Bool {
        ActivationPromptEligibilityService.isSuppressed(
            tripID: trip.id,
            in: TravelPreferencesStorage.decodeActivationPromptState(from: activationPromptStateData)
        )
    }

    private var isShowingError: Binding<Bool> {
        Binding {
            errorMessage != nil
        } set: { isPresented in
            if isPresented == false {
                errorMessage = nil
            }
        }
    }

    var body: some View {
        GlassPanel {
            VStack(alignment: .leading, spacing: 14) {
                Text("Trip Lifecycle")
                    .font(.headline)
                    .fontDesign(.rounded)

                Label(statusSummary, systemImage: trip.status.systemImage)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                if canEditSchedule {
                    DatePicker("Exact start", selection: $exactStartDate, in: trip.windowStartDate...trip.windowEndDate, displayedComponents: .date)

                    if let scheduledEndDate {
                        Label("Ends \(scheduledEndDate.formatted(date: .abbreviated, time: .omitted))", systemImage: "calendar.badge.clock")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if let scheduleValidationMessage {
                        Label(scheduleValidationMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }

                    HStack {
                        Button(trip.status == .planned ? "Update Exact Dates" : "Set Exact Dates", systemImage: "calendar.badge.checkmark") {
                            setExactStartDate()
                        }
                        .buttonStyle(.glassProminent)
                        .disabled(scheduleValidationMessage != nil)
                        .accessibilityHint("Saves the exact start date and calculated end date")

                        if trip.status == .planned {
                            Button("Clear Exact Date", systemImage: "calendar.badge.minus") {
                                clearExactStartDate()
                            }
                            .buttonStyle(.glass)
                            .accessibilityHint("Returns this planned trip to Open Trips")
                        }
                    }
                }

                if trip.status != .closed {
                    HStack {
                        if trip.status == .open || trip.status == .planned {
                            Button("Make Active", systemImage: "play.fill") {
                                proposedActivationDate = .now
                                pendingAction = .activate
                            }
                            .buttonStyle(.glass)
                            .accessibilityHint(activationAccessibilityHint)
                        }

                        if trip.status == .active {
                            Button("Finish Trip", systemImage: "checkmark.circle.fill") {
                                pendingAction = .finish
                            }
                            .buttonStyle(.glassProminent)
                            .accessibilityHint("Asks for confirmation before moving this trip to Closed Trips as completed")
                        }

                        Button("Cancel Trip", systemImage: "xmark.circle.fill", role: .destructive) {
                            pendingAction = .cancel
                        }
                        .buttonStyle(.glass)
                        .accessibilityHint("Destructive action. Asks for confirmation before moving this trip to Closed Trips as cancelled")
                    }
                } else {
                    Button("Delete Trip", systemImage: "trash", role: .destructive) {
                        pendingAction = .delete
                    }
                    .buttonStyle(.glass)
                    .accessibilityHint("Destructive action. Asks for confirmation before permanently removing this trip and all associated plans")
                }

                if isActivationPromptSuppressed {
                    Button("Ask Again for This Trip", systemImage: "bell.badge") {
                        resetActivationPromptSuppression()
                    }
                    .buttonStyle(.glass)
                    .accessibilityHint("Allows Trip Planner to show activation prompts for this trip again")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onChange(of: trip.exactStartDate) {
            exactStartDate = trip.exactStartDate ?? trip.windowStartDate
        }
        .confirmationDialog(
            pendingAction?.title ?? "Update Trip",
            isPresented: Binding {
                pendingAction != nil
            } set: { isPresented in
                if isPresented == false {
                    pendingAction = nil
                }
            },
            titleVisibility: .visible
        ) {
            if let pendingAction {
                Button(pendingAction.confirmButtonTitle, role: pendingAction.role) {
                    perform(pendingAction)
                }
            }

            Button("Keep Editing", role: .cancel) { }
        } message: {
            Text(pendingAction?.message(for: trip, proposedActivationDate: proposedActivationDate) ?? "")
        }
        .alert("Trip Not Updated", isPresented: isShowingError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage ?? "Review the trip and try again.")
        }
    }

    private var statusSummary: String {
        switch trip.status {
        case .open:
            return "Open trips stay flexible until you choose an exact start date or start the trip."
        case .planned:
            return "Planned for \(trip.exactDateDisplayString)."
        case .active:
            if let activatedAt = trip.activatedAt {
                return "Active since \(activatedAt.formatted(date: .abbreviated, time: .shortened))."
            }
            return "This trip is active."
        case .closed:
            let outcome = trip.effectiveClosedOutcome?.rawValue ?? ClosedTripOutcome.completed.rawValue
            if let closedAt = trip.closedAt {
                return "\(outcome) on \(closedAt.formatted(date: .abbreviated, time: .shortened))."
            }
            return outcome
        }
    }

    private var activationAccessibilityHint: String {
        if trip.exactStartDate == nil {
            return "Asks you to confirm today's date as the trip start before moving this trip to Active Trips"
        }

        return "Asks for confirmation before moving this trip to Active Trips"
    }

    private func setExactStartDate() {
        do {
            _ = try TripLifecycleService.setExactStartDate(exactStartDate, for: trip)
            try saveTripChanges()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func clearExactStartDate() {
        do {
            try TripLifecycleService.clearExactStartDate(for: trip)
            try saveTripChanges()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func perform(_ action: LifecycleConfirmation) {
        if action == .delete {
            deleteTrip()
            return
        }

        do {
            switch action {
            case .activate:
                try TripLifecycleService.activate(trip, at: proposedActivationDate)
            case .finish:
                try TripLifecycleService.close(trip, outcome: .completed)
            case .cancel:
                try TripLifecycleService.close(trip, outcome: .cancelled)
            case .delete:
                break
            }

            try saveTripChanges()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func resetActivationPromptSuppression() {
        let state = TravelPreferencesStorage.decodeActivationPromptState(from: activationPromptStateData)
        let updatedState = ActivationPromptEligibilityService.resetSuppression(tripID: trip.id, in: state)
        activationPromptStateData = TravelPreferencesStorage.encodeActivationPromptState(updatedState)
    }
}

private enum LifecycleConfirmation: String, Identifiable {
    case activate
    case finish
    case cancel
    case delete

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .activate:
            return "Make Trip Active?"
        case .finish:
            return "Finish Trip?"
        case .cancel:
            return "Cancel Trip?"
        case .delete:
            return "Delete Trip?"
        }
    }

    func message(for trip: Trip, proposedActivationDate: Date) -> String {
        switch self {
        case .activate:
            if trip.exactStartDate == nil {
                return "This will set the exact start date to \(proposedActivationDate.formatted(date: .abbreviated, time: .omitted)) and move the trip to Active Trips."
            }
            return "This moves the trip into Active Trips. You can have more than one active trip."
        case .finish:
            return "This closes the trip and marks the outcome as completed."
        case .cancel:
            return "This closes the trip and marks the outcome as cancelled."
        case .delete:
            return "This permanently removes \"\(trip.title)\" and all associated plans. This cannot be undone."
        }
    }

    var confirmButtonTitle: String {
        switch self {
        case .activate:
            return "Make Active"
        case .finish:
            return "Finish Trip"
        case .cancel:
            return "Cancel Trip"
        case .delete:
            return "Delete Trip"
        }
    }

    var role: ButtonRole? {
        switch self {
        case .cancel, .delete:
            return .destructive
        default:
            return nil
        }
    }
}
