import SwiftUI
import SwiftGOAP

/// Canonical F.E.A.R.-style combat scenario from Jeff Orkin's original GOAP
/// paper. Pure `BooleanWorldState` — every fact is a single bit. The user can
/// toggle facts to see the plan rebuild itself.
enum CombatFact: Int, CaseIterable {
    case hasGun = 0
    case gunLoaded
    case atCover
    case enemyDead

    var label: String {
        switch self {
        case .hasGun:     return "Has gun"
        case .gunLoaded:  return "Gun loaded"
        case .atCover:    return "At cover"
        case .enemyDead:  return "Enemy dead"
        }
    }

    var icon: String {
        switch self {
        case .hasGun:     return "scope"
        case .gunLoaded:  return "circle.grid.cross"
        case .atCover:    return "shield.fill"
        case .enemyDead:  return "skull"
        }
    }
}

struct FEARCombatView: View {
    @State private var state = BooleanWorldState.facts(
        CombatFact.allCases.map { ($0, false) }
    )

    private let actions: [BasicAction<BooleanWorldState>] = [
        BasicAction(
            name: "Pick up gun",
            cost: 2,
            preconditions: BooleanWorldState.facts([(CombatFact.hasGun, false)]),
            effects:       BooleanWorldState.facts([(CombatFact.hasGun, true)])
        ),
        BasicAction(
            name: "Load gun",
            cost: 1,
            preconditions: BooleanWorldState.facts([
                (CombatFact.hasGun, true), (CombatFact.gunLoaded, false)
            ]),
            effects: BooleanWorldState.facts([(CombatFact.gunLoaded, true)])
        ),
        BasicAction(
            name: "Take cover",
            cost: 1,
            preconditions: BooleanWorldState.facts([(CombatFact.atCover, false)]),
            effects:       BooleanWorldState.facts([(CombatFact.atCover, true)])
        ),
        BasicAction(
            name: "Shoot enemy",
            cost: 3,
            preconditions: BooleanWorldState.facts([
                (CombatFact.hasGun, true), (CombatFact.gunLoaded, true)
            ]),
            effects: BooleanWorldState.facts([
                (CombatFact.enemyDead, true), (CombatFact.gunLoaded, false)
            ])
        ),
        BasicAction(
            name: "Snipe from cover",
            cost: 1,
            preconditions: BooleanWorldState.facts([
                (CombatFact.hasGun, true),
                (CombatFact.gunLoaded, true),
                (CombatFact.atCover, true)
            ]),
            effects: BooleanWorldState.facts([
                (CombatFact.enemyDead, true), (CombatFact.gunLoaded, false)
            ])
        ),
    ]

    private let goal = BooleanWorldState.facts([(CombatFact.enemyDead, true)])
    private let goalLabel = "Enemy is dead"

    private var plan: GOAPPlan<BasicAction<BooleanWorldState>>? {
        GOAPPlanner<BooleanWorldState>().plan(
            from: state, goal: goal, actions: actions
        )
    }

    var body: some View {
        ScenarioDetail(
            title: "F.E.A.R. Combat",
            goalLabel: goalLabel,
            goalIcon: "skull",
            goalTint: .red,
            tagline: "The canonical Jeff Orkin example. Toggle facts and watch the plan rewire itself."
        ) {
            VStack(alignment: .leading, spacing: 12) {
                Text("World").font(.headline)
                ForEach(CombatFact.allCases, id: \.self) { fact in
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
                stepDetail: { action in
                    "cost \(action.cost)"
                }
            )
        } actionsContent: {
            ActionLibrary(
                actions: actions,
                preconditionsText: { booleanFactSummary($0.preconditions) },
                effectsText: { booleanFactSummary($0.effects) }
            )
        }
    }
}

/// Renders a `BooleanWorldState` as a list of `Fact=true/false` strings for a
/// given fact enum.
func booleanFactSummary(_ s: BooleanWorldState) -> String {
    let parts: [String] = CombatFact.allCases.compactMap { fact in
        guard let v = s.get(fact) else { return nil }
        return "\(fact.label) = \(v ? "true" : "false")"
    }
    return parts.isEmpty ? "(none)" : parts.joined(separator: " · ")
}
