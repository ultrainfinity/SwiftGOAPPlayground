import SwiftUI
import SwiftGOAP

/// Renders a `GOAPPlan` as a stepped timeline. Each row is one action; the
/// trajectory of states is implicit (the planner already computed it — we
/// don't bother showing intermediate states in this view).
struct PlanCard<Action: GOAPAction>: View {
    let plan: GOAPPlan<Action>?
    /// Title to show for each action row.
    let stepLabel: (Action) -> String
    /// Secondary detail (cost, hint, etc.) shown next to each step.
    let stepDetail: (Action) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Plan").font(.headline)
                Spacer()
                if let plan {
                    if plan.isEmpty {
                        Text("Goal already satisfied")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.green)
                    } else {
                        Text("\(plan.count) step\(plan.count == 1 ? "" : "s") · cost \(plan.totalCost)")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if let plan {
                if plan.isEmpty {
                    Label("Nothing to do — the world already satisfies the goal.", systemImage: "checkmark.seal.fill")
                        .font(.subheadline)
                        .foregroundStyle(.green)
                        .padding(.vertical, 4)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(Array(plan.actions.enumerated()), id: \.offset) { i, action in
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(Color.indigo.gradient)
                                        .frame(width: 26, height: 26)
                                    Text("\(i + 1)")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.white)
                                }
                                VStack(alignment: .leading) {
                                    Text(stepLabel(action)).font(.subheadline.weight(.semibold))
                                    Text(stepDetail(action))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                        }
                    }
                }
            } else {
                Label("No plan exists from this world state.", systemImage: "xmark.octagon.fill")
                    .font(.subheadline)
                    .foregroundStyle(.red)
                    .padding(.vertical, 4)
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
    }
}
