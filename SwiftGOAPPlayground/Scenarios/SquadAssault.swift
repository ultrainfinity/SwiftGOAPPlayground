import SwiftUI
import SwiftGOAP

/// Planning in levels. To the top level "Engage" is one action with a cost
/// and an effect; when the plan reaches it, a sub-planner works out how —
/// and "Arm" inside it is a sub-planner in turn. `planHierarchically` expands
/// the whole tree, and says what went wrong when a level's plan does not
/// survive being expanded.
enum SquadFact: Int, CaseIterable {
    case hasGun = 0
    case gunLoaded
    case hasAmmo
    case atCover
    case hasKnife
    case wounded
    case gunJammed
    case enemyDead
    case reported

    var label: String {
        switch self {
        case .hasGun:    return "Has gun"
        case .gunLoaded: return "Gun loaded"
        case .hasAmmo:   return "Has ammo"
        case .atCover:   return "At cover"
        case .hasKnife:  return "Has knife"
        case .wounded:   return "Wounded"
        case .gunJammed: return "Gun jammed"
        case .enemyDead: return "Enemy dead"
        case .reported:  return "Reported in"
        }
    }

    var icon: String {
        switch self {
        case .hasGun:    return "scope"
        case .gunLoaded: return "circle.grid.cross"
        case .hasAmmo:   return "shippingbox"
        case .atCover:   return "shield.fill"
        case .hasKnife:  return "scissors"
        case .wounded:   return "bandage.fill"
        case .gunJammed: return "exclamationmark.triangle.fill"
        case .enemyDead: return "skull"
        case .reported:  return "antenna.radiowaves.left.and.right"
        }
    }

    /// The soldier's situation: what the screen lets you flip.
    static let editable: [SquadFact] = [.hasGun, .gunLoaded, .hasAmmo, .atCover, .hasKnife, .wounded, .gunJammed]
}

struct SquadAssaultView: View {
    typealias Action = BasicAction<BooleanWorldState>
    typealias SquadTask = GOAPTask<Action>
    typealias Outcome = Result<GOAPHierarchicalPlan<Action>, GOAPHierarchyError>

    enum RecoveryChoice: String, CaseIterable {
        case none = "No recovery"
        case replan = "Replan"

        var goapValue: GOAPHierarchyRecovery {
            switch self {
            case .none:   return .none
            case .replan: return .replan(maxAttempts: 3)
            }
        }
    }

    @State private var state = SquadAssaultView.start
    @State private var recovery: RecoveryChoice = .none

    static let start = BooleanWorldState.facts(SquadFact.allCases.map { ($0, false) })

    private static func act(
        _ name: String, cost: Int = 1, needs: [(SquadFact, Bool)], gives: [(SquadFact, Bool)]
    ) -> Action {
        BasicAction(
            name: name, cost: cost,
            preconditions: BooleanWorldState.facts(needs), effects: BooleanWorldState.facts(gives)
        )
    }

    /// "Arm": the gun ends up in hand and loaded. Its sub-goal is its own
    /// effects, as they come out in the state it is reached in.
    static let arm = GOAPSubPlanner<Action>(
        name: "Arm",
        cost: 2,
        preconditions: BooleanWorldState.facts([(SquadFact, Bool)]()),
        effects: BooleanWorldState.facts([(SquadFact.hasGun, true), (SquadFact.gunLoaded, true)]),
        children: [
            .primitive(act("Pick up gun", needs: [(.hasGun, false)], gives: [(.hasGun, true)])),
            .primitive(act("Find ammo", cost: 2, needs: [(.hasAmmo, false)], gives: [(.hasAmmo, true)])),
            .primitive(act(
                "Load gun",
                needs: [(.hasGun, true), (.gunLoaded, false), (.hasAmmo, true)],
                gives: [(.gunLoaded, true), (.hasAmmo, false)]
            )),
        ]
    )

    /// "Engage": the enemy ends up dead, by gun or by knife. To the level
    /// above it costs 3 and needs cover; what it takes inside is found out
    /// when the plan gets there. A jammed gun and no knife, and there is no
    /// way through — which the level above cannot see.
    static let engage = GOAPSubPlanner<Action>(
        name: "Engage",
        cost: 3,
        preconditions: BooleanWorldState.facts([(SquadFact.atCover, true)]),
        effects: BooleanWorldState.facts([(SquadFact.enemyDead, true)]),
        children: [
            .subPlanner(arm),
            .primitive(act(
                "Shoot",
                needs: [(.hasGun, true), (.gunLoaded, true), (.gunJammed, false)],
                gives: [(.gunLoaded, false), (.enemyDead, true)]
            )),
            .primitive(act("Stab", cost: 4, needs: [(.hasKnife, true), (.wounded, false)], gives: [(.enemyDead, true)])),
            .primitive(act("Bandage", cost: 2, needs: [(.wounded, true)], gives: [(.wounded, false)])),
        ]
    )

    /// What the top level plans with: three plain actions and one
    /// sub-planner. "Call support" does what "Engage" does at twice the
    /// price, so it is the route of last resort.
    static let tasks: [SquadTask] = [
        .primitive(act("Take cover", needs: [(.atCover, false)], gives: [(.atCover, true)])),
        .subPlanner(engage),
        .primitive(act("Call support", cost: 6, needs: [(.atCover, true)], gives: [(.enemyDead, true)])),
        .primitive(act("Radio in", needs: [(.enemyDead, true)], gives: [(.reported, true)])),
    ]

    static let goal = BooleanWorldState.facts([(SquadFact.reported, true)])

    /// The whole tree, expanded. With recovery, a level whose plan breaks on
    /// expansion is planned again from where it broke, around the sub-planner
    /// that could not be expanded.
    static func plan(from state: BooleanWorldState, recovery: GOAPHierarchyRecovery) -> Outcome {
        GOAPPlanner<BooleanWorldState>().planHierarchically(
            from: state, goal: goal, tasks: tasks, recovery: recovery
        )
    }

    /// The top level alone: a sub-planner is one step here.
    static func outline(from state: BooleanWorldState) -> GOAPPlan<SquadTask>? {
        GOAPPlanner<BooleanWorldState>().plan(from: state, goal: goal, actions: tasks)
    }

    private var outcome: Outcome { Self.plan(from: state, recovery: recovery.goapValue) }

    var body: some View {
        ScenarioDetail(
            title: "Squad Assault",
            goalLabel: "Enemy down, reported in",
            goalIcon: "person.3.fill",
            goalTint: .teal,
            tagline: "A plan of plans. The top level sees \"Engage\" as one step; a sub-planner expands it, and \"Arm\" inside that. Jam the gun with no knife at hand and the expansion fails — then switch recovery on.",
            visualizer: {
                // The search of the top level, where a sub-planner is an
                // action like any other.
                VisualizerScreen(
                    title: "Squad Assault · top level",
                    start: state, goal: Self.goal, actions: Self.tasks,
                    summarize: squadSummary
                )
            }
        ) {
            VStack(alignment: .leading, spacing: 12) {
                Text("World").font(.headline)
                ForEach(SquadFact.editable, id: \.self) { fact in
                    Toggle(isOn: Binding(
                        get: { state.get(fact) ?? false },
                        set: { state.set(fact, to: $0) }
                    )) {
                        Label(fact.label, systemImage: fact.icon)
                    }
                    .tint(.indigo)
                }

                Divider()

                Picker("Recovery", selection: $recovery) {
                    ForEach(RecoveryChoice.allCases, id: \.self) { choice in
                        Text(choice.rawValue).tag(choice)
                    }
                }
                .pickerStyle(.segmented)
            }
        } planContent: {
            HierarchyCard(outcome: outcome, topLevel: Self.outline(from: state))
        } actionsContent: {
            VStack(spacing: 18) {
                ActionLibrary(
                    actions: Self.tasks,
                    preconditionsText: { booleanFactSummary($0.preconditions, facts: SquadFact.allCases) },
                    effectsText: { booleanFactSummary($0.effects, facts: SquadFact.allCases) }
                )
                SubPlannerLibrary(subPlanner: Self.engage, state: state)
                SubPlannerLibrary(subPlanner: Self.arm, state: state)
            }
        }
    }
}

func squadSummary(_ s: BooleanWorldState) -> String {
    let held = SquadFact.allCases.filter { s.get($0) == true }.map { String(describing: $0) }
    return held.isEmpty ? "(nothing)" : held.joined(separator: " · ")
}

// MARK: - The plan as a tree

/// One line of a hierarchical plan: a primitive step, or a sub-planner
/// followed by the steps it expanded into, one level in.
struct HierarchyRow: Equatable {
    let depth: Int
    let name: String
    let isSubPlanner: Bool
    /// What the step costs the level it belongs to.
    let cost: Int
}

/// A hierarchical plan read top to bottom, depth first.
func hierarchyRows<Action: GOAPAction>(_ plan: GOAPHierarchicalPlan<Action>, depth: Int = 0) -> [HierarchyRow] {
    var rows: [HierarchyRow] = []
    for (index, step) in plan.steps.enumerated() {
        switch step {
        case .primitive(let action):
            rows.append(HierarchyRow(
                depth: depth, name: action.name, isSubPlanner: false, cost: action.cost(in: plan.states[index])
            ))
        case .subPlan(let subPlanner, let inner):
            rows.append(HierarchyRow(
                depth: depth, name: subPlanner.name, isSubPlanner: true, cost: subPlanner.cost(in: plan.states[index])
            ))
            rows += hierarchyRows(inner, depth: depth + 1)
        }
    }
    return rows
}

/// Why a hierarchical plan could not be made, in a sentence.
func describe(_ error: GOAPHierarchyError) -> String {
    switch error {
    case .noPlan:
        return "The top level has no route to the goal."
    case .refinementFailed(let subPlanner, let depth):
        return "\"\(subPlanner)\" looked fine from above, and its own actions cannot reach what it promises (level \(depth)). With recovery the level above would plan around it."
    case .inconsistent(let after, let depth):
        return "Expanding \"\(after)\" left a state in which the rest of the plan does not hold (level \(depth))."
    case .depthExceeded(let subPlanner, let depth):
        return "\"\(subPlanner)\" would nest deeper than allowed (level \(depth))."
    case .nodeLimitReached(let subPlanner, let depth):
        return "A search ran out of budget at level \(depth)\(subPlanner.map { " while expanding \"\($0)\"" } ?? "")."
    }
}

struct HierarchyCard<Action: GOAPAction>: View {
    let outcome: Result<GOAPHierarchicalPlan<Action>, GOAPHierarchyError>
    let topLevel: GOAPPlan<GOAPTask<Action>>?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Plan").font(.headline)
                Spacer()
                if case .success(let plan) = outcome, !plan.steps.isEmpty {
                    let flat = plan.flattened
                    Text("\(flat.count) step\(flat.count == 1 ? "" : "s") to carry out · cost \(flat.totalCost)")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }

            if let topLevel, !topLevel.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    Text("As the top level sees it").font(.caption.weight(.semibold))
                    Text(topLevel.actions.map(\.name).joined(separator: " → ") + " · cost \(topLevel.totalCost)")
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            switch outcome {
            case .success(let plan) where plan.steps.isEmpty:
                Label("Nothing to do — the world already satisfies the goal.", systemImage: "checkmark.seal.fill")
                    .font(.subheadline)
                    .foregroundStyle(.green)
            case .success(let plan):
                let rows = hierarchyRows(plan)
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(rows.indices, id: \.self) { index in
                        let row = rows[index]
                        HStack(spacing: 8) {
                            Image(systemName: row.isSubPlanner ? "square.stack.3d.down.right.fill" : "circle.fill")
                                .font(row.isSubPlanner ? .caption : .system(size: 6))
                                .foregroundStyle(row.isSubPlanner ? Color.teal : Color.indigo)
                                .frame(width: 16)
                            Text(row.name)
                                .font(row.isSubPlanner ? .subheadline.weight(.semibold) : .subheadline)
                            Spacer()
                            Text(row.isSubPlanner ? "sub-planner · cost \(row.cost)" : "cost \(row.cost)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.leading, CGFloat(row.depth) * 20)
                    }
                }
            case .failure(let error):
                Label(describe(error), systemImage: "xmark.octagon.fill")
                    .font(.subheadline)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
    }
}

/// What a sub-planner plans with, and what it has to reach from the state on
/// screen.
private struct SubPlannerLibrary: View {
    let subPlanner: GOAPSubPlanner<BasicAction<BooleanWorldState>>
    let state: BooleanWorldState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Inside \"\(subPlanner.name)\"", systemImage: "square.stack.3d.down.right.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.teal)
            ActionLibrary(
                actions: subPlanner.subActions(in: state),
                preconditionsText: { booleanFactSummary($0.preconditions, facts: SquadFact.allCases) },
                effectsText: { booleanFactSummary($0.effects, facts: SquadFact.allCases) }
            )
        }
    }
}
