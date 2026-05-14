import SwiftUI
import SwiftGOAP

/// Runs the `TracedPlanner` for a scenario's inputs and hands the result off
/// to `TraceView` for rendering. Generic over State+Action so every scenario
/// can reuse it.
struct VisualizerScreen<S: WorldState, Action: GOAPAction>: View
where Action.State == S {
    let title: String
    let start: S
    let goal: S.Conditions
    let actions: [Action]
    let summarize: (S) -> String

    @State private var result: (plan: GOAPPlan<Action>?, trace: TracedPlanner<S>.Trace)?

    var body: some View {
        Group {
            if let result {
                TraceView(
                    title: title,
                    trace: result.trace,
                    planCost: result.plan?.totalCost,
                    planLength: result.plan?.count
                )
            } else {
                ProgressView("Running A*…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task {
            // Run on appearance — the search is microseconds for our scenarios,
            // so no need for off-main dispatch.
            let r = TracedPlanner<S>().plan(
                from: start, goal: goal, actions: actions,
                summarize: summarize
            )
            self.result = r
        }
    }
}

/// Same but for the `actionsFor:` closure variant — Dungeon Explorer.
struct VisualizerScreenDynamic<S: WorldState, Action: GOAPAction>: View
where Action.State == S {
    let title: String
    let start: S
    let goal: S.Conditions
    let actionsFor: (S) -> [Action]
    let summarize: (S) -> String

    @State private var result: (plan: GOAPPlan<Action>?, trace: TracedPlanner<S>.Trace)?

    var body: some View {
        Group {
            if let result {
                TraceView(
                    title: title,
                    trace: result.trace,
                    planCost: result.plan?.totalCost,
                    planLength: result.plan?.count
                )
            } else {
                ProgressView("Running A*…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task {
            // Honest tracing: pass the actionsFor closure straight through so
            // each expansion sees the action set its state actually emits.
            let r = TracedPlanner<S>().plan(
                from: start, goal: goal,
                actionsFor: actionsFor,
                summarize: summarize
            )
            self.result = r
        }
    }
}
