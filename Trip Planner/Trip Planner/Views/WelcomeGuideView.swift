import SwiftUI

struct WelcomeGuideView: View {
    var dismiss: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Plan your trip.")
                            .font(.largeTitle.bold())
                        Text("Trip Planner keeps your travel ideas organized from first thought to final stop.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 20) {
                        GuideRow(
                            symbol: "tray",
                            color: .teal,
                            title: "Start with an open trip",
                            description: "Add a destination, travel window, and trip length. Leave dates flexible until you're ready to commit."
                        )

                        GuideRow(
                            symbol: "calendar.badge.checkmark",
                            color: .blue,
                            title: "Lock in your dates",
                            description: "Set an exact start date when you're ready — the trip moves to Planned and your itinerary window is set."
                        )

                        GuideRow(
                            symbol: "sparkles",
                            color: .purple,
                            title: "Draft an itinerary with AI",
                            description: "Use on-device generation to get a suggested itinerary. Review and edit everything before saving. Requires Apple Intelligence."
                        )
                    }
                }
                .padding(.horizontal)
                .padding(.top, 8)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Get Started") {
                        dismiss()
                    }
                    .bold()
                }
            }
        }
    }
}

private struct GuideRow: View {
    let symbol: String
    let color: Color
    let title: String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(color)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
