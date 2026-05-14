import SwiftUI
import SwiftGOAP

/// Demonstrates `RichWorldState` — numeric facts (wood count) combined with
/// boolean facts (hasAxe, atForest). The goal "wood ≥ N" exercises numeric
/// conditions and `.add` effects.
struct ResourceGatheringView: View {
    @State private var hasAxe = false
    @State private var atForest = false
    @State private var wood = 0
    @State private var goalWood = 5

    private var state: RichWorldState {
        RichWorldState([
            "hasAxe":   .bool(hasAxe),
            "atForest": .bool(atForest),
            "wood":     .integer(wood)
        ])
    }

    private var actions: [BasicAction<RichWorldState>] {
        [
            BasicAction(
                name: "Buy axe",
                cost: 5,
                preconditions: ["hasAxe": .equals(.bool(false))],
                effects:       ["hasAxe": .set(.bool(true))]
            ),
            BasicAction(
                name: "Walk to forest",
                cost: 2,
                preconditions: ["atForest": .equals(.bool(false))],
                effects:       ["atForest": .set(.bool(true))]
            ),
            BasicAction(
                name: "Chop tree",
                cost: 1,
                preconditions: [
                    "hasAxe":   .equals(.bool(true)),
                    "atForest": .equals(.bool(true))
                ],
                effects: ["wood": .add(1)]
            ),
            BasicAction(
                name: "Forage branch",
                cost: 3,
                preconditions: ["atForest": .equals(.bool(true))],
                effects:       ["wood": .add(1)]
            ),
        ]
    }

    private var goal: [String: StateCondition] {
        ["wood": .greaterThanOrEqual(Double(goalWood))]
    }

    private var plan: GOAPPlan<BasicAction<RichWorldState>>? {
        GOAPPlanner<RichWorldState>().plan(
            from: state, goal: goal, actions: actions
        )
    }

    var body: some View {
        ScenarioDetail(
            title: "Resource Gathering",
            goalLabel: "Wood ≥ \(goalWood)",
            goalIcon: "tree.fill",
            goalTint: .green,
            tagline: "Numeric goal: stack enough wood. With an axe and a route to the forest, chopping is cheap; without, the planner falls back to foraging.",
            visualizer: {
                VisualizerScreen(
                    title: "Resource Gathering",
                    start: state, goal: goal, actions: actions,
                    summarize: richSummary
                )
            }
        ) {
            VStack(alignment: .leading, spacing: 12) {
                Text("World").font(.headline)
                Toggle(isOn: $hasAxe) {
                    Label("Has axe", systemImage: "hammer.fill")
                }.tint(.indigo)
                Toggle(isOn: $atForest) {
                    Label("At forest", systemImage: "tree.fill")
                }.tint(.indigo)

                Stepper(value: $wood, in: 0...20) {
                    Label("Wood: \(wood)", systemImage: "leaf.fill")
                }

                Divider()

                Stepper(value: $goalWood, in: 1...10) {
                    Label("Goal wood: \(goalWood)", systemImage: "flag.checkered")
                }
            }
        } planContent: {
            PlanCard(
                plan: plan,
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

func describeConditions(_ conds: [String: StateCondition]) -> String {
    if conds.isEmpty { return "(none)" }
    return conds.sorted { $0.key < $1.key }.map { key, cond in
        "\(key) \(describeCondition(cond))"
    }.joined(separator: " · ")
}

func describeEffects(_ effs: [String: StateEffect]) -> String {
    if effs.isEmpty { return "(none)" }
    return effs.sorted { $0.key < $1.key }.map { key, eff in
        switch eff {
        case .set(let v):        return "\(key) := \(describeValue(v))"
        case .add(let d):        return "\(key) += \(formatNumber(d))"
        case .subtract(let d):   return "\(key) -= \(formatNumber(d))"
        }
    }.joined(separator: " · ")
}

func describeCondition(_ c: StateCondition) -> String {
    switch c {
    case .equals(let v):              return "= \(describeValue(v))"
    case .notEquals(let v):           return "≠ \(describeValue(v))"
    case .greaterThan(let n):         return "> \(formatNumber(n))"
    case .greaterThanOrEqual(let n):  return "≥ \(formatNumber(n))"
    case .lessThan(let n):            return "< \(formatNumber(n))"
    case .lessThanOrEqual(let n):     return "≤ \(formatNumber(n))"
    }
}

func describeValue(_ v: StateValue) -> String {
    switch v {
    case .bool(let b):     return b ? "true" : "false"
    case .integer(let i):  return "\(i)"
    case .real(let d):     return formatNumber(d)
    case .text(let s):     return "\"\(s)\""
    }
}

func formatNumber(_ d: Double) -> String {
    d.rounded() == d ? String(Int(d)) : String(format: "%.2f", d)
}

/// Compact one-line summary of a RichWorldState for use in the search-trace
/// visualizer. Sorts keys for determinism.
func richSummary(_ s: RichWorldState) -> String {
    s.values.sorted { $0.key < $1.key }
        .map { "\($0.key)=\(describeValue($0.value))" }
        .joined(separator: " · ")
}
