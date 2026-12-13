import SwiftUI
import SwiftGOAP

/// A plan is made once; `GOAPAgent` lives with it. Tick by tick it is shown
/// the world and says which action should be running: it moves along its
/// plan as work gets done, searches again only when the plan stops fitting,
/// lets a more important goal take over, and leaves out for a while an
/// action that was reported as failed.
enum WatchFact: Int, CaseIterable {
    case atPost = 0
    case atStore
    case hasOil
    case lampLit
    case intruderAtLarge

    var label: String {
        switch self {
        case .atPost:          return "At the post"
        case .atStore:         return "At the store"
        case .hasOil:          return "Carrying oil"
        case .lampLit:         return "Lamp is lit"
        case .intruderAtLarge: return "Intruder at large"
        }
    }

    var icon: String {
        switch self {
        case .atPost:          return "flag.fill"
        case .atStore:         return "building.2.fill"
        case .hasOil:          return "drop.fill"
        case .lampLit:         return "lightbulb.fill"
        case .intruderAtLarge: return "figure.run"
        }
    }

    /// What can happen to the guard from outside: the lamp goes out, the
    /// oil is lost, an intruder shows up.
    static let events: [WatchFact] = [.lampLit, .hasOil, .intruderAtLarge]
}

/// The night, apart from its screen: the world, the agent and what the agent
/// said on each tick.
struct NightWatch {
    typealias Action = BasicAction<BooleanWorldState>

    struct Entry: Identifiable, Equatable {
        let id: Int
        let time: Int
        let text: String
    }

    private static func act(
        _ name: String, cost: Int = 1, needs: [(WatchFact, Bool)], gives: [(WatchFact, Bool)]
    ) -> Action {
        BasicAction(
            name: name, cost: cost,
            preconditions: BooleanWorldState.facts(needs), effects: BooleanWorldState.facts(gives)
        )
    }

    static let actions: [Action] = [
        act("Walk to store", cost: 2, needs: [(.atPost, true)], gives: [(.atPost, false), (.atStore, true)]),
        act("Fetch oil", needs: [(.atStore, true), (.hasOil, false)], gives: [(.hasOil, true)]),
        act("Walk to post", cost: 2, needs: [(.atStore, true)], gives: [(.atStore, false), (.atPost, true)]),
        act("Refill lamp", needs: [(.atPost, true), (.hasOil, true), (.lampLit, false)],
            gives: [(.lampLit, true), (.hasOil, false)]),
        act("Sound the alarm", needs: [(.atPost, true), (.intruderAtLarge, true)], gives: [(.intruderAtLarge, false)]),
    ]

    /// Goals are states to keep, not jobs to do: each holds on a quiet night,
    /// and the agent acts when one stops holding — the most important first.
    static let goals: [GOAPGoal<BooleanWorldState>] = [
        GOAPGoal(name: "Raise the alarm",
                 conditions: BooleanWorldState.facts([(WatchFact.intruderAtLarge, false)]), priority: 10),
        GOAPGoal(name: "Keep the lamp lit",
                 conditions: BooleanWorldState.facts([(WatchFact.lampLit, true)]), priority: 5),
        GOAPGoal(name: "Stand guard",
                 conditions: BooleanWorldState.facts([(WatchFact.atPost, true)]), priority: 1),
    ]

    /// A quiet night: at the post, lamp lit, nobody about.
    static let quiet = BooleanWorldState.facts([
        (WatchFact.atPost, true), (WatchFact.atStore, false), (WatchFact.hasOil, false),
        (WatchFact.lampLit, true), (WatchFact.intruderAtLarge, false),
    ])

    /// A failed action is left out of plans for five ticks, twice as long
    /// if it fails again.
    static let policy = GOAPAgentPolicy(failureCooldown: 5)

    var world = NightWatch.quiet
    var agent = GOAPAgent(goals: NightWatch.goals, actions: NightWatch.actions, policy: NightWatch.policy)
    /// The action the guard is in the middle of.
    var doing: Action?
    /// Ticks of work it still takes. An action takes as many ticks as it
    /// costs, so a walk takes two, and its effects reach the world when the
    /// work is done — unless something else takes over first.
    var ticksLeft = 0
    var last: GOAPAgentUpdate<Action>?
    var log: [Entry] = []

    /// One tick: a tick of work goes into the action in hand, then the agent
    /// is shown the world and says what should be running now. The agent
    /// decides; carrying an action out is the game's part, played here.
    mutating func step() {
        if let doing {
            ticksLeft -= 1
            if ticksLeft == 0 { world = world.applying(doing.effects) }
        }
        let update = agent.update(observing: world)
        if let current = update.current {
            // A new action, or the same one asked for again after its work
            // was done and the world did not keep the result.
            if update.started != nil || doing == nil || ticksLeft <= 0 {
                doing = current
                ticksLeft = current.cost
            }
        } else {
            doing = nil
            ticksLeft = 0
        }
        last = update
        note("\(update)")
    }

    /// The action in hand does not work out: the lamp will not take the oil,
    /// the door is stuck. Its effects never happen, and the agent is told.
    mutating func failCurrent() {
        guard let failed = doing else { return }
        agent.reportFailure(of: failed)
        doing = nil
        ticksLeft = 0
        note("reported: \(failed.name) failed")
    }

    mutating func reset() {
        self = NightWatch()
    }

    private mutating func note(_ text: String) {
        log.append(Entry(id: log.count, time: agent.time, text: text))
    }

    /// The steps of the agent's plan that are still ahead, the one in hand
    /// first.
    var remaining: [Action] {
        guard let plan = agent.plan, let index = agent.stepIndex, index < plan.count else { return [] }
        return Array(plan.actions[index...])
    }
}

struct NightWatchView: View {
    @State private var night = NightWatch()

    private var goalLabel: String {
        switch night.agent.status {
        case .running: return night.agent.currentGoal?.name ?? "—"
        case .idle:    return "All quiet"
        case .stuck:   return "Stuck"
        }
    }

    /// What the visualizer searches for: the goal the agent is after, or
    /// the first that does not hold.
    private var searchedGoal: GOAPGoal<BooleanWorldState> {
        night.agent.currentGoal
            ?? NightWatch.goals.first { !night.world.satisfies($0.conditions) }
            ?? NightWatch.goals[0]
    }

    var body: some View {
        ScenarioDetail(
            title: "Night Watch",
            goalLabel: goalLabel,
            goalIcon: "moon.stars.fill",
            goalTint: .indigo,
            tagline: "An agent following its plans. Put the lamp out and step through the errand; bring an intruder in while the guard is walking and a more important goal takes over; make an action fail and the agent plans without it for a while.",
            visualizer: {
                VisualizerScreen(
                    title: "Night Watch · \(searchedGoal.name)",
                    start: night.world, goal: searchedGoal.conditions, actions: NightWatch.actions,
                    summarize: watchSummary
                )
            }
        ) {
            VStack(alignment: .leading, spacing: 12) {
                Text("World").font(.headline)
                Label(night.world.get(WatchFact.atStore) == true ? "Guard is at the store" : "Guard is at the post",
                      systemImage: night.world.get(WatchFact.atStore) == true ? WatchFact.atStore.icon : WatchFact.atPost.icon)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ForEach(WatchFact.events, id: \.self) { fact in
                    Toggle(isOn: Binding(
                        get: { night.world.get(fact) ?? false },
                        set: { night.world.set(fact, to: $0) }
                    )) {
                        Label(fact.label, systemImage: fact.icon)
                    }
                    .tint(.indigo)
                }
                Text("Flip a fact to make something happen to the guard, then step.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } planContent: {
            AgentCard(
                night: night,
                step: { night.step() },
                fail: { night.failCurrent() },
                reset: { night.reset() }
            )
        } actionsContent: {
            ActionLibrary(
                actions: NightWatch.actions,
                preconditionsText: { booleanFactSummary($0.preconditions, facts: WatchFact.allCases) },
                effectsText: { booleanFactSummary($0.effects, facts: WatchFact.allCases) }
            )
        }
    }
}

func watchSummary(_ s: BooleanWorldState) -> String {
    booleanFactSummary(s, facts: WatchFact.allCases)
}

/// The agent as it stands: its status, the goal it is after, the action in
/// hand and the rest of the plan, what it has banned, and its log.
struct AgentCard: View {
    let night: NightWatch
    let step: () -> Void
    let fail: () -> Void
    let reset: () -> Void

    private var statusText: String {
        switch night.agent.status {
        case .running: return "Running"
        case .idle:    return "Idle — every goal holds"
        case .stuck:   return "Stuck — a goal does not hold and has no plan"
        }
    }

    private var statusTint: Color {
        switch night.agent.status {
        case .running: return .indigo
        case .idle:    return .green
        case .stuck:   return .red
        }
    }

    var body: some View {
        let remaining = night.remaining
        let bans = night.agent.diagnostics.bannedActions
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Agent").font(.headline)
                Spacer()
                Text("tick \(night.agent.time) · \(night.agent.diagnostics.searchCount) search\(night.agent.diagnostics.searchCount == 1 ? "" : "es")")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            if night.last == nil {
                Text("The agent has not been shown the world yet. Step to begin.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Label(statusText, systemImage: "circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(statusTint)

                if let goal = night.agent.currentGoal {
                    Text("Goal: \(goal.name) (priority \(goal.priority))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if !remaining.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(remaining.indices, id: \.self) { index in
                            HStack(spacing: 8) {
                                Image(systemName: index == 0 ? "play.circle.fill" : "circle")
                                    .foregroundStyle(index == 0 ? Color.indigo : Color.secondary)
                                Text(remaining[index].name)
                                    .font(index == 0 ? .subheadline.weight(.semibold) : .subheadline)
                                Spacer()
                                if index == 0 {
                                    Text(night.doing == nil
                                         ? "up next"
                                         : "in hand · \(night.ticksLeft) tick\(night.ticksLeft == 1 ? "" : "s") left")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }

            if !bans.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Left out of plans").font(.caption.weight(.semibold))
                    ForEach(bans.indices, id: \.self) { index in
                        Text("\(bans[index].name) — until tick \(bans[index].until)")
                            .font(.caption.monospaced())
                            .foregroundStyle(.orange)
                    }
                }
            }

            HStack(spacing: 10) {
                Button(action: step) {
                    Label("Step", systemImage: "forward.frame.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.indigo)

                Button(action: fail) {
                    Label("Action fails", systemImage: "xmark")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.red)
                .disabled(night.doing == nil)

                Button(action: reset) {
                    Image(systemName: "arrow.counterclockwise")
                }
                .buttonStyle(.bordered)
            }

            if !night.log.isEmpty {
                Divider()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Log").font(.caption.weight(.semibold))
                    ForEach(night.log.suffix(8).reversed()) { entry in
                        HStack(alignment: .top, spacing: 6) {
                            Text("\(entry.time)")
                                .font(.caption2.monospacedDigit().weight(.bold))
                                .foregroundStyle(.indigo)
                                .frame(width: 22, alignment: .trailing)
                            Text(entry.text)
                                .font(.caption2.monospaced())
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
    }
}
