import SwiftUI
import SwiftGOAP

/// A break-in that, as often as not, cannot be done — which is the point.
/// `GOAPPlanner.plan` answers "no plan" with `nil`. `GOAPPlanner.search`
/// answers with a `GOAPSearchReport`: whether the goal is out of reach or the
/// search ran out of budget, how much work it did, how near it got and which
/// actions never applied.
enum HeistFact: Int, CaseIterable {
    case hasKeycard = 0
    case hasCrowbar
    case hasRadio
    case guardAway
    case doorOpen
    case inVault
    case hasLoot
    case gotAway
    case hasLockpick

    var label: String {
        switch self {
        case .hasKeycard:  return "Has keycard"
        case .hasCrowbar:  return "Has crowbar"
        case .hasRadio:    return "Has radio"
        case .guardAway:   return "Guard is away"
        case .doorOpen:    return "Door open"
        case .inVault:     return "In vault"
        case .hasLoot:     return "Has loot"
        case .gotAway:     return "Got away"
        case .hasLockpick: return "Has lockpick"
        }
    }

    var icon: String {
        switch self {
        case .hasKeycard:  return "creditcard.fill"
        case .hasCrowbar:  return "wrench.adjustable.fill"
        case .hasRadio:    return "antenna.radiowaves.left.and.right"
        case .guardAway:   return "figure.walk"
        case .doorOpen:    return "door.left.hand.open"
        case .inVault:     return "lock.open.fill"
        case .hasLoot:     return "shippingbox.fill"
        case .gotAway:     return "figure.run"
        case .hasLockpick: return "key.fill"
        }
    }

    /// What the thief starts with or finds: the facts the screen lets you
    /// flip. Nobody has a lockpick, so "Pick the lock" never applies.
    static let editable: [HeistFact] = [.hasKeycard, .hasCrowbar, .hasRadio, .guardAway]
}

struct VaultHeistView: View {
    typealias Action = BasicAction<BooleanWorldState>

    @State private var state = VaultHeistView.start
    @State private var maxNodes = 20

    /// The thief starts with a keycard for the door and a radio to draw the
    /// guard off with.
    static let start = BooleanWorldState.facts(
        HeistFact.allCases.map { ($0, $0 == .hasKeycard || $0 == .hasRadio) }
    )

    static let actions: [Action] = [
        BasicAction(
            name: "Swipe keycard",
            cost: 1,
            preconditions: BooleanWorldState.facts([(HeistFact.hasKeycard, true), (HeistFact.doorOpen, false)]),
            effects:       BooleanWorldState.facts([(HeistFact.doorOpen, true)])
        ),
        BasicAction(
            name: "Distract guard",
            cost: 2,
            preconditions: BooleanWorldState.facts([(HeistFact.hasRadio, true), (HeistFact.guardAway, false)]),
            effects:       BooleanWorldState.facts([(HeistFact.guardAway, true)])
        ),
        BasicAction(
            name: "Pry door open",
            cost: 4,
            preconditions: BooleanWorldState.facts([
                (HeistFact.hasCrowbar, true), (HeistFact.guardAway, true), (HeistFact.doorOpen, false)
            ]),
            effects: BooleanWorldState.facts([(HeistFact.doorOpen, true)])
        ),
        BasicAction(
            name: "Pick the lock",
            cost: 2,
            preconditions: BooleanWorldState.facts([(HeistFact.hasLockpick, true), (HeistFact.doorOpen, false)]),
            effects:       BooleanWorldState.facts([(HeistFact.doorOpen, true)])
        ),
        BasicAction(
            name: "Enter vault",
            cost: 1,
            preconditions: BooleanWorldState.facts([(HeistFact.doorOpen, true), (HeistFact.inVault, false)]),
            effects:       BooleanWorldState.facts([(HeistFact.inVault, true)])
        ),
        BasicAction(
            name: "Grab the loot",
            cost: 1,
            preconditions: BooleanWorldState.facts([(HeistFact.inVault, true), (HeistFact.hasLoot, false)]),
            effects:       BooleanWorldState.facts([(HeistFact.hasLoot, true)])
        ),
        BasicAction(
            name: "Slip away",
            cost: 1,
            preconditions: BooleanWorldState.facts([(HeistFact.hasLoot, true), (HeistFact.guardAway, true)]),
            effects:       BooleanWorldState.facts([(HeistFact.gotAway, true)])
        ),
    ]

    /// Two facts, so that a search can get part of the way: in with a
    /// keycard and no way past the guard, it reaches the loot and stops
    /// there, and the report says so.
    static let goal = BooleanWorldState.facts([(HeistFact.hasLoot, true), (HeistFact.gotAway, true)])

    /// `search` is `plan` that explains itself. `maxNodes` is how many states
    /// the planner may expand before it gives up.
    static func report(from state: BooleanWorldState, maxNodes: Int) -> GOAPSearchReport<Action> {
        GOAPPlanner<BooleanWorldState>(maxNodes: maxNodes).search(from: state, goal: goal, actions: actions)
    }

    private var report: GOAPSearchReport<Action> {
        Self.report(from: state, maxNodes: maxNodes)
    }

    var body: some View {
        ScenarioDetail(
            title: "Vault Heist",
            goalLabel: "Get the loot and get away",
            goalIcon: "shippingbox.fill",
            goalTint: .orange,
            tagline: "When there is no plan, the search report says why: the goal is out of reach, or the budget ran out. Take the radio away, or squeeze the budget, and read how far the search got.",
            visualizer: {
                VisualizerScreen(
                    title: "Vault Heist",
                    start: state, goal: Self.goal, actions: Self.actions,
                    summarize: heistSummary
                )
            }
        ) {
            VStack(alignment: .leading, spacing: 12) {
                Text("World").font(.headline)
                ForEach(HeistFact.editable, id: \.self) { fact in
                    Toggle(isOn: Binding(
                        get: { state.get(fact) ?? false },
                        set: { state.set(fact, to: $0) }
                    )) {
                        Label(fact.label, systemImage: fact.icon)
                    }
                    .tint(.indigo)
                }

                Divider()

                Stepper(value: $maxNodes, in: 1...20) {
                    Label("Search budget: \(maxNodes) expansion\(maxNodes == 1 ? "" : "s")", systemImage: "gauge.with.dots.needle.33percent")
                }
            }
        } planContent: {
            VStack(spacing: 18) {
                SearchReportCard(report: report)
                PlanCard(
                    plan: report.plan,
                    stepLabel: { $0.name },
                    stepDetail: { "cost \($0.cost)" }
                )
            }
        } actionsContent: {
            ActionLibrary(
                actions: Self.actions,
                preconditionsText: { booleanFactSummary($0.preconditions, facts: HeistFact.allCases) },
                effectsText: { booleanFactSummary($0.effects, facts: HeistFact.allCases) }
            )
        }
    }
}

func heistSummary(_ s: BooleanWorldState) -> String {
    // Only what is true: nine facts in full do not fit a row.
    let held = HeistFact.allCases.filter { s.get($0) == true }.map { String(describing: $0) }
    return held.isEmpty ? "(nothing)" : held.joined(separator: " · ")
}

/// What a `GOAPSearchReport` holds, laid out: the outcome, the work done and,
/// when there is no plan, how near the search got and what never applied.
struct SearchReportCard<Action: GOAPAction>: View {
    let report: GOAPSearchReport<Action>

    /// The outcome in words, for the screen and for anything that checks it.
    static func outcome(of report: GOAPSearchReport<Action>) -> (title: String, detail: String) {
        switch report.failure {
        case nil:
            return ("Plan found", "The search reached a state that satisfies the goal.")
        case .unreachable?:
            return (
                "Goal unreachable",
                "Every state the actions can reach was examined, and none satisfies the goal. More search would not help: the world or the actions have to change."
            )
        case .nodeLimitReached?:
            return (
                "Search budget ran out",
                "The search stopped at its limit with states still left to try. Whether a plan exists is unknown — a larger budget may find one."
            )
        }
    }

    private var tint: Color {
        switch report.failure {
        case nil:                 return .green
        case .unreachable?:       return .red
        case .nodeLimitReached?:  return .orange
        }
    }

    private var icon: String {
        switch report.failure {
        case nil:                 return "checkmark.seal.fill"
        case .unreachable?:       return "xmark.octagon.fill"
        case .nodeLimitReached?:  return "hourglass.bottomhalf.filled"
        }
    }

    var body: some View {
        let outcome = Self.outcome(of: report)
        let statistics = report.statistics
        VStack(alignment: .leading, spacing: 12) {
            Text("Search report").font(.headline)

            Label(outcome.title, systemImage: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
            Text(outcome.detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                ReportStat(label: "expanded", value: statistics.expandedNodes)
                ReportStat(label: "generated", value: statistics.generatedNodes)
                ReportStat(label: "reached", value: statistics.reachedStates)
                ReportStat(label: "frontier", value: statistics.peakFrontier)
            }

            if report.failure != nil {
                Divider()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Closest it got").font(.caption.weight(.semibold))
                    Text(report.closest.isEmpty
                         ? "Nothing it could do brought the goal nearer than the start."
                         : report.closest.actions.map(\.name).joined(separator: " → "))
                        .font(.caption.monospaced())
                        .fixedSize(horizontal: false, vertical: true)
                    Text("\(report.remainingDistance) goal fact\(report.remainingDistance == 1 ? "" : "s") still unmet there")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                if !report.inapplicableActions.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Never applicable").font(.caption.weight(.semibold))
                        Text(report.inapplicableActions.joined(separator: " · "))
                            .font(.caption.monospaced())
                            .fixedSize(horizontal: false, vertical: true)
                        Text("Offered in every state the search visited; their preconditions held in none.")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
    }
}

private struct ReportStat: View {
    let label: String
    let value: Int

    var body: some View {
        VStack(spacing: 2) {
            Text("\(value)").font(.subheadline.monospacedDigit().weight(.semibold))
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
}
