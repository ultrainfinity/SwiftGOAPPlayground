import SwiftUI
import SwiftGOAP

/// A reference panel listing every action defined for a scenario, with its
/// preconditions, effects, and cost. Helps users understand *why* the planner
/// chose what it chose — the answer is always "look at the preconditions".
struct ActionLibrary<Action: GOAPAction>: View {
    let actions: [Action]
    let preconditionsText: (Action) -> String
    let effectsText: (Action) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Action library").font(.headline)
                Spacer()
                Text("\(actions.count)")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 10) {
                ForEach(actions.indices, id: \.self) { i in
                    let a = actions[i]
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(a.name).font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("cost \(a.cost)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        ActionRow(label: "pre", text: preconditionsText(a))
                        ActionRow(label: "eff", text: effectsText(a))
                    }
                    .padding(10)
                    .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 10))
                }
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
    }
}

private struct ActionRow: View {
    let label: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(label)
                .font(.caption2.monospaced().weight(.bold))
                .foregroundStyle(.indigo)
                .frame(width: 26, alignment: .leading)
            Text(text)
                .font(.caption.monospaced())
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
