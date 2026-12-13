import Foundation
import SwiftGOAP

/// A drop-in alternative to `GOAPPlanner` that records every step of its
/// search so the visualizer can show *how* the planner arrived at a plan,
/// not just the plan itself.
///
/// The same algorithm as SwiftGOAP's `GOAPPlanner`: A\* with closed set +
/// reopen-on-better-g, returning a plan of the same cost. Its count of
/// expansions is one more than `GOAPSearchStatistics.expandedNodes` from
/// `GOAPPlanner.search`, which leaves out the goal state; and between states
/// of equal f-score the two may pick a different one first, so now and then
/// the counts differ by another state or two. Performance is intentionally slightly
/// worse — the frontier is a linear scan for min-fScore so the per-step view
/// is straightforward — but this only matters for the visualizer scenarios
/// (≤100 expansions), not for production planning.
public final class TracedPlanner<State: WorldState> {

    public struct Trace {
        public var events: [Event] = []
        public var totalExpansions: Int = 0
        public var maxFrontierSize: Int = 0
        public var finalClosedSize: Int = 0
        public var elapsedSeconds: Double = 0
        /// Indices into `events` for the chain leading to the goal — the
        /// expansions that actually contributed to the returned plan. Used by
        /// the visualizer to highlight on-path nodes.
        public var planEventIndices: [Int] = []
    }

    public struct Event: Identifiable {
        public let id = UUID()
        public let index: Int          // chronological order
        public let kind: Kind
        public let depth: Int          // distance from start along cameFrom
        public let gScore: Int
        public let fScore: Int
        public let stateSummary: String
        public let parentIndex: Int?   // event index that produced this state
        public let actionName: String?

        public enum Kind: String {
            case startEnqueued = "start"
            case relaxed = "enqueued"
            case reopened = "reopened"
            case expanded = "expanded"
            case goalReached = "goal!"
            case noPlan = "no plan"
        }
    }

    public init() {}

    /// Plans and traces. Returns the plan (or nil if unreachable) and the
    /// trace of every state the search touched.
    public func plan<Action: GOAPAction>(
        from start: State,
        goal: State.Conditions,
        actions: [Action],
        summarize: (State) -> String = { "\($0)" }
    ) -> (plan: GOAPPlan<Action>?, trace: Trace) where Action.State == State {
        plan(from: start, goal: goal, actionsFor: { _ in actions }, summarize: summarize)
    }

    /// Plans and traces with a state-dependent action generator. Mirrors
    /// `GOAPPlanner.plan(from:goal:actionsFor:)` from SwiftGOAP.
    public func plan<Action: GOAPAction>(
        from start: State,
        goal: State.Conditions,
        actionsFor: (State) -> [Action],
        summarize: (State) -> String = { "\($0)" }
    ) -> (plan: GOAPPlan<Action>?, trace: Trace) where Action.State == State {

        var trace = Trace()
        let started = Date()

        // Trivial: start already satisfies the goal.
        if start.satisfies(goal) {
            trace.events.append(.init(
                index: 0, kind: .goalReached, depth: 0,
                gScore: 0, fScore: 0,
                stateSummary: summarize(start),
                parentIndex: nil, actionName: nil
            ))
            trace.planEventIndices = [0]
            trace.totalExpansions = 1
            trace.elapsedSeconds = Date().timeIntervalSince(started)
            return (GOAPPlan(actions: [], states: [start]), trace)
        }

        var gScore: [State: Int] = [start: 0]
        var cameFrom: [State: (predecessor: State, action: Action)] = [:]
        var depthMap: [State: Int] = [start: 0]
        var closed: Set<State> = []

        /// Each frontier entry knows the f-score Xcode dequeues by min f.
        var frontier: [(state: State, fScore: Int)] = []
        let startF = start.heuristicDistance(to: goal)
        frontier.append((start, startF))

        /// State → most recent trace event for that state (used to set
        /// parentIndex on relaxations).
        var lastEventForState: [State: Int] = [:]

        // Emit the start event.
        var eventCounter = 0
        trace.events.append(.init(
            index: eventCounter, kind: .startEnqueued, depth: 0,
            gScore: 0, fScore: startF,
            stateSummary: summarize(start),
            parentIndex: nil, actionName: nil
        ))
        lastEventForState[start] = eventCounter
        eventCounter += 1

        while !frontier.isEmpty {
            // Linear-scan min-f dequeue. Fine for ≤100 nodes.
            var minIdx = 0
            for i in 1..<frontier.count {
                if frontier[i].fScore < frontier[minIdx].fScore { minIdx = i }
            }
            let current = frontier.remove(at: minIdx).state

            if closed.contains(current) { continue }
            closed.insert(current)

            let currentG = gScore[current] ?? .max
            let currentDepth = depthMap[current] ?? 0
            let currentF = currentG + current.heuristicDistance(to: goal)

            let expandedIndex = eventCounter
            trace.events.append(.init(
                index: eventCounter, kind: .expanded, depth: currentDepth,
                gScore: currentG, fScore: currentF,
                stateSummary: summarize(current),
                parentIndex: lastEventForState[current],
                actionName: cameFrom[current]?.action.name
            ))
            lastEventForState[current] = eventCounter
            eventCounter += 1
            trace.totalExpansions += 1

            if current.satisfies(goal) {
                // Mark this expansion as the goal-reached event.
                trace.events.append(.init(
                    index: eventCounter, kind: .goalReached, depth: currentDepth,
                    gScore: currentG, fScore: currentG,
                    stateSummary: summarize(current),
                    parentIndex: expandedIndex, actionName: nil
                ))
                let goalEventIndex = eventCounter
                eventCounter += 1

                // Reconstruct the plan and figure out which trace events
                // contributed to the final path.
                var actionsPath: [Action] = []
                var statesPath: [State] = [current]
                var node = current
                var onPath: [Int] = [goalEventIndex, expandedIndex]
                while let prev = cameFrom[node] {
                    actionsPath.append(prev.action)
                    statesPath.append(prev.predecessor)
                    if let idx = lastEventForState[prev.predecessor] {
                        onPath.append(idx)
                    }
                    node = prev.predecessor
                }
                actionsPath.reverse()
                statesPath.reverse()
                trace.planEventIndices = onPath.reversed()
                trace.maxFrontierSize = max(trace.maxFrontierSize, frontier.count)
                trace.finalClosedSize = closed.count
                trace.elapsedSeconds = Date().timeIntervalSince(started)
                return (
                    GOAPPlan(actions: actionsPath, states: statesPath),
                    trace
                )
            }

            for action in actionsFor(current) {
                guard current.satisfies(action.preconditions) else { continue }
                let stepCost = action.cost(in: current)
                let next = current.applying(action.effects)
                let tentativeG = currentG + stepCost

                if tentativeG < (gScore[next] ?? .max) {
                    let wasReopened = closed.contains(next)
                    gScore[next] = tentativeG
                    cameFrom[next] = (current, action)
                    depthMap[next] = currentDepth + 1
                    closed.remove(next)
                    let nextF = tentativeG + next.heuristicDistance(to: goal)
                    frontier.append((next, nextF))

                    trace.events.append(.init(
                        index: eventCounter,
                        kind: wasReopened ? .reopened : .relaxed,
                        depth: currentDepth + 1,
                        gScore: tentativeG, fScore: nextF,
                        stateSummary: summarize(next),
                        parentIndex: expandedIndex,
                        actionName: action.name
                    ))
                    lastEventForState[next] = eventCounter
                    eventCounter += 1
                    trace.maxFrontierSize = max(trace.maxFrontierSize, frontier.count)
                }
            }
        }

        // Search exhausted with no solution.
        trace.events.append(.init(
            index: eventCounter, kind: .noPlan, depth: 0,
            gScore: 0, fScore: 0,
            stateSummary: "—",
            parentIndex: nil, actionName: nil
        ))
        trace.finalClosedSize = closed.count
        trace.elapsedSeconds = Date().timeIntervalSince(started)
        return (nil, trace)
    }
}
