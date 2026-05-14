import SwiftUI
import SwiftGOAP

/// The smallest possible GOAP demo: a single goal, two actions, two facts.
/// Lives as the front-door scenario so first-time users see something they
/// can fully grok in 10 seconds before moving on to F.E.A.R. and friends.
enum HelloFact: Int, CaseIterable {
    case atKitchen = 0
    case hasCoffee

    var label: String {
        switch self {
        case .atKitchen: return "At kitchen"
        case .hasCoffee: return "Has coffee"
        }
    }

    var icon: String {
        switch self {
        case .atKitchen: return "house.fill"
        case .hasCoffee: return "cup.and.saucer.fill"
        }
    }
}

struct HelloGOAPView: View {
    @State private var state = BooleanWorldState.facts(
        HelloFact.allCases.map { ($0, false) }
    )

    private let actions: [BasicAction<BooleanWorldState>] = [
        BasicAction(
            name: "Walk to kitchen",
            cost: 1,
            preconditions: BooleanWorldState.facts([(HelloFact.atKitchen, false)]),
            effects:       BooleanWorldState.facts([(HelloFact.atKitchen, true)])
        ),
        BasicAction(
            name: "Brew coffee",
            cost: 1,
            preconditions: BooleanWorldState.facts([
                (HelloFact.atKitchen, true),
                (HelloFact.hasCoffee, false)
            ]),
            effects: BooleanWorldState.facts([(HelloFact.hasCoffee, true)])
        ),
    ]

    private let goal = BooleanWorldState.facts([(HelloFact.hasCoffee, true)])
    private let goalLabel = "Has coffee"

    private var plan: GOAPPlan<BasicAction<BooleanWorldState>>? {
        GOAPPlanner<BooleanWorldState>().plan(from: state, goal: goal, actions: actions)
    }

    var body: some View {
        ScenarioDetail(
            title: "Hello GOAP",
            goalLabel: goalLabel,
            goalIcon: "cup.and.saucer.fill",
            goalTint: .brown,
            tagline: "The smallest GOAP demo: two facts, two actions. Flip 'At kitchen' off and watch the plan grow from one step to two.",
            visualizer: {
                VisualizerScreen(
                    title: "Hello GOAP",
                    start: state, goal: goal, actions: actions,
                    summarize: helloSummary
                )
            }
        ) {
            VStack(alignment: .leading, spacing: 12) {
                Text("World").font(.headline)
                ForEach(HelloFact.allCases, id: \.self) { fact in
                    Toggle(isOn: Binding(
                        get: { state.get(fact) ?? false },
                        set: { state.set(fact, to: $0) }
                    )) {
                        Label(fact.label, systemImage: fact.icon)
                    }
                    .tint(.indigo)
                }
            }
        } planContent: {
            PlanCard(
                plan: plan,
                stepLabel: { $0.name },
                stepDetail: { "cost \($0.cost)" }
            )
        } actionsContent: {
            ActionLibrary(
                actions: actions,
                preconditionsText: { booleanFactSummary($0.preconditions, facts: HelloFact.allCases) },
                effectsText: { booleanFactSummary($0.effects, facts: HelloFact.allCases) }
            )
        }
    }
}

private func helloSummary(_ s: BooleanWorldState) -> String {
    HelloFact.allCases.compactMap { f -> String? in
        guard let v = s.get(f) else { return nil }
        return "\(f.label)=\(v ? "T" : "F")"
    }.joined(separator: " · ")
}
