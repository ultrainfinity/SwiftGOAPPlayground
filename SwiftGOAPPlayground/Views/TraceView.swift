import SwiftUI
import SwiftGOAP

/// Renders a `TracedPlanner.Trace` as a stats panel + a chronological log of
/// every event the search emitted. Events on the final plan path are
/// highlighted; dead ends are dimmed. The whole point: make A\* not magic.
struct TraceView<State: WorldState>: View {
    let title: String
    let trace: TracedPlanner<State>.Trace
    let planCost: Int?
    let planLength: Int?

    private var onPathSet: Set<Int> { Set(trace.planEventIndices) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                statsCard

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Search log").font(.headline)
                        Spacer()
                        Text("\(trace.events.count) events")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Text("Highlighted rows are on the final plan path. Dimmed rows were explored but didn't lead to the goal.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    LazyVStack(alignment: .leading, spacing: 6) {
                        ForEach(trace.events) { event in
                            EventRow(
                                event: event,
                                isOnPath: onPathSet.contains(event.index)
                            )
                        }
                    }
                }
                .padding(16)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
            }
            .padding()
        }
        .navigationTitle("Search · \(title)")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var statsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Stats").font(.headline)

            statsGrid
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    @ViewBuilder
    private var statsGrid: some View {
        let cols = [
            GridItem(.flexible(), spacing: 12),
            GridItem(.flexible(), spacing: 12),
            GridItem(.flexible(), spacing: 12)
        ]
        LazyVGrid(columns: cols, spacing: 12) {
            StatTile(
                label: "Expansions",
                value: "\(trace.totalExpansions)",
                tint: .indigo,
                icon: "arrow.triangle.branch"
            )
            StatTile(
                label: "Plan length",
                value: planLength.map(String.init) ?? "—",
                tint: .green,
                icon: "list.number"
            )
            StatTile(
                label: "Plan cost",
                value: planCost.map(String.init) ?? "—",
                tint: .orange,
                icon: "dollarsign.circle"
            )
            StatTile(
                label: "Max frontier",
                value: "\(trace.maxFrontierSize)",
                tint: .cyan,
                icon: "tray.full"
            )
            StatTile(
                label: "Closed",
                value: "\(trace.finalClosedSize)",
                tint: .gray,
                icon: "lock"
            )
            StatTile(
                label: "Elapsed",
                value: String(format: "%.2f ms", trace.elapsedSeconds * 1000),
                tint: .pink,
                icon: "stopwatch"
            )
        }
    }
}

private struct StatTile: View {
    let label: String
    let value: String
    let tint: Color
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .foregroundStyle(tint)
                Text(label)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.title3.weight(.semibold).monospacedDigit())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(tint.opacity(0.10), in: RoundedRectangle(cornerRadius: 8))
    }
}

private struct EventRow<State: WorldState>: View {
    let event: TracedPlanner<State>.Event
    let isOnPath: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            // Step index column
            Text("#\(event.index)")
                .font(.caption.monospacedDigit().weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .leading)

            // Event-type chip
            Text(event.kind.rawValue)
                .font(.caption2.weight(.bold))
                .padding(.horizontal, 6).padding(.vertical, 2)
                .background(kindColor.opacity(0.18), in: Capsule())
                .foregroundStyle(kindColor)

            // Body
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    if let action = event.actionName {
                        Text(action).font(.subheadline.weight(.semibold))
                    }
                    Spacer(minLength: 0)
                    Text("g=\(event.gScore)  f=\(event.fScore)  d=\(event.depth)")
                        .font(.caption2.monospaced())
                        .foregroundStyle(.secondary)
                }
                Text(event.stateSummary)
                    .font(.caption.monospaced())
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(8)
        .background(
            isOnPath
                ? Color.indigo.opacity(0.10)
                : Color.clear,
            in: RoundedRectangle(cornerRadius: 8)
        )
        .opacity(isOnPath ? 1.0 : 0.55)
        .overlay(alignment: .leading) {
            if isOnPath {
                Rectangle()
                    .fill(.indigo)
                    .frame(width: 3)
                    .clipShape(RoundedRectangle(cornerRadius: 2))
            }
        }
    }

    private var kindColor: Color {
        switch event.kind {
        case .startEnqueued: return .blue
        case .relaxed:       return .gray
        case .reopened:      return .orange
        case .expanded:      return .indigo
        case .goalReached:   return .green
        case .noPlan:        return .red
        }
    }
}
