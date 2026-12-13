import SwiftUI
import SwiftGOAP

/// The facts of the scenario. A `RichWorldState` is laid out from this
/// list: every fact is declared once, with the kind of value it holds, and
/// `schema` is where that layout is worked out — once, so it has to be a
/// `static let`.
enum GatherFact: Int, RichFact {
    case hasAxe, atForest, wood

    var kind: FactKind {
        switch self {
        case .hasAxe, .atForest: return .bool
        case .wood:              return .number
        }
    }

    static let schema = RichSchema<GatherFact>()
}

/// Demonstrates `RichWorldState` — numeric facts (wood count) combined with
/// boolean facts (hasAxe, atForest). The goal "wood ≥ N" exercises numeric
/// conditions and `.add` effects.
struct ResourceGatheringView: View {
    typealias World = RichWorldState<GatherFact>

    @State private var hasAxe = false
    @State private var atForest = false
    @State private var wood = 0
    @State private var goalWood = 5

    static func world(hasAxe: Bool, atForest: Bool, wood: Int) -> World {
        [.hasAxe: .bool(hasAxe), .atForest: .bool(atForest), .wood: .integer(wood)]
    }

    private var state: World {
        Self.world(hasAxe: hasAxe, atForest: atForest, wood: wood)
    }

    /// Made once: conditions and effects are resolved to places in the
    /// state when an action is created, so that the planner does not look
    /// facts up while it searches. A bare value means "equals it" in a
    /// condition and "set to it" in an effect.
    static let actions: [BasicAction<World>] = [
        BasicAction(
            name: "Buy axe",
            cost: 5,
            preconditions: [.hasAxe: false],
            effects:       [.hasAxe: true]
        ),
        BasicAction(
            name: "Walk to forest",
            cost: 2,
            preconditions: [.atForest: false],
            effects:       [.atForest: true]
        ),
        BasicAction(
            name: "Chop tree",
            cost: 1,
            preconditions: [.hasAxe: true, .atForest: true],
            effects:       [.wood: .add(1)]
        ),
        BasicAction(
            name: "Forage branch",
            cost: 3,
            preconditions: [.atForest: true],
            effects:       [.wood: .add(1)]
        ),
    ]

    static func goal(wood: Int) -> RichConditions<GatherFact> {
        [.wood: .atLeast(Double(wood))]
    }

    private var actions: [BasicAction<World>] { Self.actions }
    private var goal: RichConditions<GatherFact> { Self.goal(wood: goalWood) }

    private var plan: GOAPPlan<BasicAction<World>>? {
        GOAPPlanner<World>().plan(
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

// Conditions and effects are compiled when they are made; `conditions` and
// `effects` read them back as dictionaries, which is what a screen wants.

func describeConditions<Fact: RichFact>(_ conds: RichConditions<Fact>) -> String {
    if conds.isEmpty { return "(none)" }
    return conds.conditions.map { (key: "\($0.key)", cond: $0.value) }.sorted { $0.key < $1.key }.map { key, cond in
        "\(key) \(describeCondition(cond))"
    }.joined(separator: " · ")
}

func describeEffects<Fact: RichFact>(_ effs: RichEffects<Fact>) -> String {
    if effs.isEmpty { return "(none)" }
    return effs.effects.map { (key: "\($0.key)", eff: $0.value) }.sorted { $0.key < $1.key }.map { key, eff in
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
/// visualizer. Sorts facts by name for determinism.
func richSummary<Fact: RichFact>(_ s: RichWorldState<Fact>) -> String {
    s.values.map { (key: "\($0.key)", value: $0.value) }.sorted { $0.key < $1.key }
        .map { "\($0.key)=\(describeValue($0.value))" }
        .joined(separator: " · ")
}
