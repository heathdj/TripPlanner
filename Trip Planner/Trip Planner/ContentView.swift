import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext

    private let appInfoProvider = BundleAppInfoProvider()

    var body: some View {
        TripPlannerRootView(appInfo: appInfoProvider.appInfo)
            .task {
                do {
                    if try TripSeedService.seedUITestScenarioIfNeeded(in: modelContext) == false {
                        try TripSeedService.seedIfNeeded(in: modelContext)
                    }
                } catch {
                    // Seeding is defensive — it short-circuits when data already exists.
                    // A throw here indicates SwiftData contention or a migration failure.
                    #if DEBUG
                    assertionFailure("Seeding failed — investigate before shipping: \(error)")
                    #else
                    print("[TripPlanner] Seeding error (non-fatal): \(error)")
                    #endif
                }
            }
    }
}
