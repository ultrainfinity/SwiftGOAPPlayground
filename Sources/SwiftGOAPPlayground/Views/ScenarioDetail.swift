import SwiftUI

/// Shared layout for every scenario screen. Has three slots:
///   - `worldContent`: the editor (toggles / sliders) for the scenario's facts
///   - `planContent`: typically a `PlanCard` showing the live plan
///   - `actionsContent`: an `ActionLibrary` listing every action
struct ScenarioDetail<WorldContent: View, PlanContent: View, ActionsContent: View>: View {
    let title: String
    let goalLabel: String
    let goalIcon: String
    let goalTint: Color
    let tagline: String

    @ViewBuilder let worldContent: WorldContent
    @ViewBuilder let planContent: PlanContent
    @ViewBuilder let actionsContent: ActionsContent

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(goalTint.gradient)
                                .frame(width: 56, height: 56)
                            Image(systemName: goalIcon)
                                .font(.title2.bold())
                                .foregroundStyle(.white)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Goal").font(.caption).foregroundStyle(.secondary)
                            Text(goalLabel).font(.title3.weight(.semibold))
                        }
                    }
                    Text(tagline)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                worldContent
                    .padding(16)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))

                planContent

                actionsContent
            }
            .padding()
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
