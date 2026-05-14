import SwiftUI
import SwiftGOAP

/// Multi-goal demo. The agent has competing pressures (hunger, thirst,
/// fatigue) and a list of goals to manage them. Two selection strategies:
///   .priority   — first goal that has a plan, ordered by priority
///   .maxUtility — best `priority - planCost` across all goals
/// Toggling the strategy live makes the trade-off concrete.
struct SurvivalView: View {
    @State private var hunger = 60
    @State private var thirst = 30
    @State private var fatigue = 40
    @State private var strategy: SelectionStrategyChoice = .priority

    enum SelectionStrategyChoice: String, CaseIterable {
        case priority = "Priority"
        case maxUtility = "Max utility"

        var goapValue: GoalSelectionStrategy {
            switch self {
            case .priority:   return .priority
            case .maxUtility: return .maxUtility
            }
        }
    }

    private var state: RichWorldState {
        RichWorldState([
            "hunger":  .integer(hunger),
            "thirst":  .integer(thirst),
            "fatigue": .integer(fatigue)
        ])
    }

    private var actions: [BasicAction<RichWorldState>] {
        [
            BasicAction(
                name: "Eat",
                cost: 4,
                preconditions: [:],
                effects: ["hunger": .subtract(40)]
            ),
            BasicAction(
                name: "Snack",
                cost: 1,
                preconditions: [:],
                effects: ["hunger": .subtract(15)]
            ),
            BasicAction(
                name: "Drink water",
                cost: 1,
                preconditions: [:],
                effects: ["thirst": .subtract(30)]
            ),
            BasicAction(
                name: "Sleep",
                cost: 8,
                preconditions: [:],
                effects: ["fatigue": .subtract(50)]
            ),
            BasicAction(
                name: "Nap",
                cost: 2,
                preconditions: [:],
                effects: ["fatigue": .subtract(20)]
            ),
        ]
    }

    private var goals: [GOAPGoal<RichWorldState>] {
        [
            GOAPGoal(name: "Manage hunger",
                     conditions: ["hunger": .lessThanOrEqual(30)],
                     priority: hunger > 70 ? 10 : 4),
            GOAPGoal(name: "Manage thirst",
                     conditions: ["thirst": .lessThanOrEqual(20)],
                     priority: thirst > 70 ? 10 : 3),
            GOAPGoal(name: "Manage fatigue",
                     conditions: ["fatigue": .lessThanOrEqual(20)],
                     priority: fatigue > 70 ? 10 : 2),
        ]
    }

    private var result: (goal: GOAPGoal<RichWorldState>, plan: GOAPPlan<BasicAction<RichWorldState>>)? {
        GOAPPlanner<RichWorldState>().plan(
            from: state, goals: goals, actions: actions, selectingBy: strategy.goapValue
        )
    }

    var body: some View {
        ScenarioDetail(
            title: "Survival Loop",
            goalLabel: result?.goal.name ?? "No achievable goal",
            goalIcon: "heart.fill",
            goalTint: .pink,
            tagline: "Three competing goals, dynamic priorities. Switch the selection strategy to compare first-achievable vs. best-utility planning.",
            visualizer: {
                // Visualizer traces the search for whichever goal the strategy
                // currently picks. If no goal is achievable, fall back to the
                // first declared one so we at least show a "no plan" trace.
                let activeGoal = result?.goal.conditions ?? goals.first!.conditions
                return VisualizerScreen(
                    title: "Survival · \(result?.goal.name ?? "no plan")",
                    start: state, goal: activeGoal, actions: actions,
                    summarize: richSummary
                )
            }
        ) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Stats").font(.headline)

                StatSlider(title: "Hunger", systemImage: "fork.knife",
                           value: $hunger, urgentAbove: 70)
                StatSlider(title: "Thirst", systemImage: "drop.fill",
                           value: $thirst, urgentAbove: 70)
                StatSlider(title: "Fatigue", systemImage: "bed.double.fill",
                           value: $fatigue, urgentAbove: 70)

                Divider()

                Picker("Selection", selection: $strategy) {
                    ForEach(SelectionStrategyChoice.allCases, id: \.self) { s in
                        Text(s.rawValue).tag(s)
                    }
                }
                .pickerStyle(.segmented)

                if let r = result {
                    Text("Picked goal: **\(r.goal.name)** (priority \(r.goal.priority), plan cost \(r.plan.totalCost), utility \(r.goal.priority - r.plan.totalCost))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        } planContent: {
            PlanCard(
                plan: result?.plan,
                stepLabel: { $0.name },
                stepDetail: { action in "cost \(action.cost)" }
            )
        } actionsContent: {
            ActionLibrary(
                actions: actions,
                preconditionsText: { describeConditions($0.preconditions) },
                effectsText: { describeEffects($0.effects) }
            )
        }
    }
}

private struct StatSlider: View {
    let title: String
    let systemImage: String
    @Binding var value: Int
    let urgentAbove: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Label("\(title): \(value)", systemImage: systemImage)
                Spacer()
                if value > urgentAbove {
                    Text("URGENT")
                        .font(.caption.bold())
                        .foregroundStyle(.red)
                }
            }
            Slider(value: Binding(
                get: { Double(value) },
                set: { value = Int($0) }
            ), in: 0...100, step: 5)
            .tint(value > urgentAbove ? .red : .indigo)
        }
    }
}
