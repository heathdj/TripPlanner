import CoreLocation
import SwiftData
import SwiftUI

struct TripDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var reviewedPlans: [ReviewedTripPlan]
    @AppStorage(TravelPreferencesStorage.Key.selectedInterestNames) private var selectedInterestNamesData = TravelPreferencesStorage.defaultSelectedInterestsData
    @AppStorage(TravelPreferencesStorage.Key.customInterestNames) private var customInterestNamesData = TravelPreferencesStorage.defaultCustomInterestsData
    @AppStorage(TravelPreferencesStorage.Key.activationPromptState) private var activationPromptStateData = TravelPreferencesStorage.defaultActivationPromptStateData
    @State private var generatedDraft: TripPlanDraft?
    @State private var editablePlan = EditableTripPlan()
    @State private var isShowingReviewSheet = false
    @State private var generationMessage: String?
    @State private var isGeneratingDraft = false
    @State private var didStartInitialGeneration = false
    @State private var hasSavedReviewedPlan = false
    @State private var editingItineraryItem: EditableItineraryItem?
    @State private var persistenceErrorMessage: String?

    let trip: Trip
    var distanceSummary: String?
    var userLocation: CLLocation?
    var nearYouDistanceKilometers = TravelSettings.defaultNearYouDistanceKilometers
    var startsGeneratingDraftOnAppear = false
    var dismissButtonTitle = "Done"
    var showsProminentDismissButton = false
    var tripPlanGenerator: any TripPlanGenerating = FoundationModelsTripPlanGenerator()
    var generatedTripSaved: (Trip) -> Void = { _ in }
    var onDeleteTrip: ((Trip) -> Void)? = nil

    private var savedPlan: ReviewedTripPlan? {
        reviewedPlans
            .filter { $0.tripID == trip.id }
            .sorted { $0.reviewedAt > $1.reviewedAt }
            .first
    }

    private var selectedInterests: [String] {
        TravelPreferencesStorage.visibleSelectedInterests(
            selected: TravelPreferencesStorage.decodeInterests(from: selectedInterestNamesData),
            custom: TravelPreferencesStorage.decodeInterests(from: customInterestNamesData)
        )
    }

    private var isGeneratedTripFlow: Bool {
        startsGeneratingDraftOnAppear
    }

    private var canSaveGeneratedTrip: Bool {
        hasSavedReviewedPlan || savedPlan != nil
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        DetailHero(trip: trip, distanceSummary: distanceSummary)
                        if showsProminentDismissButton && isGeneratedTripFlow == false {
                            Button(dismissButtonTitle, systemImage: "rectangle.grid.2x2.fill") {
                                dismiss()
                            }
                            .buttonStyle(.glassProminent)
                            .accessibilityHint("Returns to the dashboard without changing trip state")
                        }
                        TripFactsGrid(trip: trip, distanceSummary: distanceSummary)
                        LifecycleSection(
                            trip: trip,
                            activationPromptStateData: $activationPromptStateData,
                            saveTripChanges: saveTripChanges,
                            deleteTrip: {
                                onDeleteTrip?(trip)
                                dismiss()
                            }
                        )
                        SavedPlanSection(plan: savedPlan)
                        GeneratedPlanSection(
                            status: tripPlanGenerator.status,
                            selectedInterests: selectedInterests,
                            draft: generatedDraft,
                            message: generationMessage,
                            isGenerating: isGeneratingDraft,
                            reviewDraft: reviewDraft,
                            generate: generateDraft
                        )
                        ItinerarySection(
                            trip: trip,
                            items: trip.itineraryItems,
                            refreshItem: refreshPlaceDetails,
                            editItem: editItineraryItem,
                            updateCompletionState: updateItineraryItemCompletionState
                        )
                    }
                    .padding()
                    .frame(maxWidth: 760)
                    .frame(maxWidth: .infinity)
                }
                .scrollEdgeEffectStyle(.soft, for: .top)
            }
            .navigationTitle(trip.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if isGeneratedTripFlow {
                        Button("Cancel") {
                            cancelGeneratedTrip()
                        }
                    } else {
                        Button(dismissButtonTitle) {
                            dismiss()
                        }
                    }
                }

                if isGeneratedTripFlow {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            saveGeneratedTrip()
                        }
                        .disabled(canSaveGeneratedTrip == false)
                    }
                }
            }
            .interactiveDismissDisabled(isGeneratedTripFlow && canSaveGeneratedTrip == false)
            .task {
                guard startsGeneratingDraftOnAppear,
                      didStartInitialGeneration == false
                else {
                    return
                }

                didStartInitialGeneration = true
                generateDraft()
            }
            .sheet(isPresented: $isShowingReviewSheet) {
                GeneratedPlanReviewSheet(
                    trip: trip,
                    plan: $editablePlan,
                    userLocation: userLocation,
                    nearYouDistanceKilometers: nearYouDistanceKilometers,
                    savePlan: saveReviewedPlan
                )
            }
            .sheet(item: $editingItineraryItem) { item in
                ItineraryItemEditSheet(
                    trip: trip,
                    item: item,
                    userLocation: userLocation,
                    nearYouDistanceKilometers: nearYouDistanceKilometers,
                    saveItem: saveEditedItineraryItem
                )
            }
            .alert("Changes Not Saved", isPresented: Binding(
                get: { persistenceErrorMessage != nil },
                set: { if !$0 { persistenceErrorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(persistenceErrorMessage ?? "")
            }
        }
    }

    private func generateDraft() {
        guard isGeneratingDraft == false else { return }

        isGeneratingDraft = true
        generationMessage = nil

        let input = TripPlanGenerationInput(
            trip: trip,
            selectedInterests: selectedInterests
        )

        Task {
            do {
                generatedDraft = try await tripPlanGenerator.generateDraft(for: input)
                if let generatedDraft {
                    generationMessage = "Adding available place details..."
                    editablePlan = await enrichedPlan(from: generatedDraft)
                    generationMessage = nil
                    isShowingReviewSheet = true
                }
            } catch let error as TripPlanGenerationError {
                generatedDraft = nil
                generationMessage = error.localizedDescription
            } catch {
                generatedDraft = nil
                generationMessage = "Trip generation failed. Try again in a moment."
            }

            isGeneratingDraft = false
        }
    }

    private func reviewDraft() {
        if let generatedDraft {
            Task {
                generationMessage = "Adding available place details..."
                editablePlan = await enrichedPlan(from: generatedDraft)
                generationMessage = nil
                isShowingReviewSheet = true
            }
        } else {
            isShowingReviewSheet = true
        }
    }

    private func saveReviewedPlan(_ plan: EditableTripPlan) throws {
        _ = try ReviewedTripPlanStore.saveReviewedPlan(
            title: plan.title,
            overview: plan.overview,
            items: plan.itineraryItems,
            for: trip,
            in: modelContext
        )
        TripLifecycleService.normalizeMigratedLifecycle(for: trip)
        trip.updatedAt = .now
        generatedDraft = nil
        hasSavedReviewedPlan = true
    }

    private func saveGeneratedTrip() {
        guard canSaveGeneratedTrip else { return }

        TripLifecycleService.normalizeMigratedLifecycle(for: trip)
        trip.updatedAt = .now

        do {
            try modelContext.save()
            generatedTripSaved(trip)
            dismiss()
        } catch {
            generationMessage = "Trip Planner could not save this trip. Try saving again."
        }
    }

    private func saveTripChanges() throws {
        try modelContext.save()
    }

    private func cancelGeneratedTrip() {
        discardGeneratedTrip()
        dismiss()
    }

    private func discardGeneratedTrip() {
        let tripID = trip.id
        let tripDescriptor = FetchDescriptor<Trip>(
            predicate: #Predicate { savedTrip in
                savedTrip.id == tripID
            }
        )
        let planDescriptor = FetchDescriptor<ReviewedTripPlan>(
            predicate: #Predicate { plan in
                plan.tripID == tripID
            }
        )

        if let savedTrips = try? modelContext.fetch(tripDescriptor) {
            savedTrips.forEach { modelContext.delete($0) }
        }

        if let savedPlans = try? modelContext.fetch(planDescriptor) {
            savedPlans.forEach { modelContext.delete($0) }
        }

        do {
            try modelContext.save()
        } catch {
            assertionFailure("modelContext.save() failed during trip discard: \(error)")
        }
    }

    private func refreshPlaceDetails(for item: ItineraryItem) {
        Task {
            guard let refreshedItem = try? await PlaceMetadataRefreshService.refreshedItem(item, in: trip),
                  let itemIndex = trip.itineraryItems.firstIndex(where: { $0.id == item.id })
            else {
                return
            }

            trip.itineraryItems[itemIndex] = refreshedItem
            trip.updateProgressFromItinerary()
            do {
                try modelContext.save()
            } catch {
                assertionFailure("modelContext.save() failed after place refresh: \(error)")
            }
        }
    }

    private func editItineraryItem(_ item: ItineraryItem) {
        editingItineraryItem = EditableItineraryItem(item: item)
    }

    private func saveEditedItineraryItem(_ item: EditableItineraryItem) throws {
        guard let itemIndex = trip.itineraryItems.firstIndex(where: { $0.id == item.id }) else { return }

        trip.itineraryItems[itemIndex] = item.itineraryItem
        trip.itineraryItems = TripStore.sortedItineraryItems(trip.itineraryItems)
        trip.updateProgressFromItinerary()
        try modelContext.save()
    }

    private func updateItineraryItemCompletionState(
        _ item: ItineraryItem,
        to state: ItineraryItemCompletionState,
        completedAt: Date = .now
    ) {
        guard trip.status == .active,
              let itemIndex = trip.itineraryItems.firstIndex(where: { $0.id == item.id })
        else {
            return
        }

        var updatedItem = trip.itineraryItems[itemIndex]
        switch state {
        case .planned:
            updatedItem.markPlanned()
        case .completed:
            updatedItem.markCompleted(at: completedAt)
        case .skipped:
            updatedItem.markSkipped()
        }

        trip.itineraryItems[itemIndex] = updatedItem
        trip.updateProgressFromItinerary()
        do {
            try modelContext.save()
        } catch {
            persistenceErrorMessage = "Trip Planner could not save your progress. Try again."
        }
    }

    private func enrichedPlan(from draft: TripPlanDraft) async -> EditableTripPlan {
        var plan = EditableTripPlan(draft: draft)
        var enrichedItems = [EditableItineraryItem]()

        for item in plan.itineraryItems {
            if let enrichedItem = try? await PlaceMetadataRefreshService.refreshedItem(item, in: trip) {
                enrichedItems.append(EditableItineraryItem(item: enrichedItem))
            } else {
                enrichedItems.append(EditableItineraryItem(
                    item: GeneratedItineraryPlaceReviewPolicy.itemForReview(
                        item,
                        durationDays: trip.durationDays
                    )
                ))
            }
        }

        plan.items = enrichedItems
        return plan
    }
}
