import SwiftUI
import SwiftGOAP

/// Shared layout for every scenario screen. Has four slots:
///   - `worldContent`: the editor (toggles / sliders) for the scenario's facts
///   - `planContent`: typically a `PlanCard` showing the live plan
///   - `actionsContent`: an `ActionLibrary` listing every action
///   - `visualizer`: an opaque destination view for the "Visualize A* search"
///     navigation link at the bottom of the screen
struct ScenarioDetail<
    WorldContent: View,
    PlanContent: View,
    ActionsContent: View,
    VisualizerContent: View
>: View {
    let title: String
    let goalLabel: String
    let goalIcon: String
    let goalTint: Color
    let tagline: String

    let worldContent: WorldContent
    let planContent: PlanContent
    let actionsContent: ActionsContent
    let visualizer: () -> VisualizerContent

    init(
        title: String,
        goalLabel: String,
        goalIcon: String,
        goalTint: Color,
        tagline: String,
        @ViewBuilder visualizer: @escaping () -> VisualizerContent,
        @ViewBuilder worldContent: () -> WorldContent,
        @ViewBuilder planContent: () -> PlanContent,
        @ViewBuilder actionsContent: () -> ActionsContent
    ) {
        self.title = title
        self.goalLabel = goalLabel
        self.goalIcon = goalIcon
        self.goalTint = goalTint
        self.tagline = tagline
        self.visualizer = visualizer
        self.worldContent = worldContent()
        self.planContent = planContent()
        self.actionsContent = actionsContent()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header

                worldContent
                    .padding(16)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))

                planContent

                NavigationLink {
                    visualizer()
                } label: {
                    Label("Visualize A* search", systemImage: "scope")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.indigo.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(.indigo)
                }

                actionsContent
            }
            .padding()
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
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
    }
}

// MARK: - Generic boolean fact summary helper

/// Renders a `BooleanWorldState` as a list of `Fact = true/false` strings for
/// any `RawRepresentable` fact enum whose `RawValue` is `Int`.
func booleanFactSummary<F: RawRepresentable>(
    _ state: BooleanWorldState,
    facts: [F]
) -> String where F.RawValue == Int {
    let parts: [String] = facts.compactMap { fact in
        guard let v = state.get(fact) else { return nil }
        return "\(String(describing: fact)) = \(v ? "true" : "false")"
    }
    return parts.isEmpty ? "(none)" : parts.joined(separator: " · ")
}
