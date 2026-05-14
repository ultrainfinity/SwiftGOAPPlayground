import SwiftUI
import SwiftGOAP

/// Demonstrates SwiftGOAP's `actionsFor:` closure overload — the planner
/// asks the scenario "which actions are applicable from THIS state?" on every
/// expansion, instead of taking a fixed action list up front.
///
/// The dungeon is five rooms in a graph. From any room you can only move to
/// adjacent rooms — so the "Walk to X" action set depends on where you are.
/// Plus three state-invariant actions: pick up key, take treasure, escape.
struct DungeonExplorerView: View {

    enum Room: String, CaseIterable, Hashable {
        case entry, hall, library, vault, exit

        var label: String { rawValue.capitalized }

        var icon: String {
            switch self {
            case .entry:   return "door.left.hand.open"
            case .hall:    return "building.columns"
            case .library: return "books.vertical.fill"
            case .vault:   return "lock.shield.fill"
            case .exit:    return "door.right.hand.open"
            }
        }
    }

    // Floor plan: undirected graph of adjacent rooms.
    private static let adjacency: [Room: [Room]] = [
        .entry:   [.hall],
        .hall:    [.entry, .library, .vault],
        .library: [.hall],
        .vault:   [.hall, .exit],
        .exit:    [.vault]
    ]

    @State private var currentRoom: Room = .entry
    @State private var hasKey: Bool = false
    @State private var hasTreasure: Bool = false

    // World state derived from @State.
    private var state: RichWorldState {
        RichWorldState([
            "room":        .text(currentRoom.rawValue),
            "hasKey":      .bool(hasKey),
            "hasTreasure": .bool(hasTreasure),
            "escaped":     .bool(false)
        ])
    }

    private let goal: [String: StateCondition] = [
        "escaped": .equals(.bool(true))
    ]

    /// Dynamic action generator — called by SwiftGOAP on every search node.
    private func actionsFor(state: RichWorldState) -> [BasicAction<RichWorldState>] {
        var actions: [BasicAction<RichWorldState>] = []

        // Movement: emit one action per adjacent room.
        if case .text(let roomName) = state.values["room"] ?? .text("entry"),
           let here = Room(rawValue: roomName) {
            for neighbor in Self.adjacency[here] ?? [] {
                actions.append(BasicAction(
                    name: "Walk to \(neighbor.label)",
                    cost: 1,
                    preconditions: ["room": .equals(.text(here.rawValue))],
                    effects:       ["room": .set(.text(neighbor.rawValue))]
                ))
            }
        }

        // State-invariant actions: only relevant in specific rooms but emitted
        // every time. The planner filters by preconditions.
        actions.append(BasicAction(
            name: "Pick up key",
            cost: 1,
            preconditions: [
                "room":   .equals(.text(Room.library.rawValue)),
                "hasKey": .equals(.bool(false))
            ],
            effects: ["hasKey": .set(.bool(true))]
        ))
        actions.append(BasicAction(
            name: "Take treasure",
            cost: 1,
            preconditions: [
                "room":        .equals(.text(Room.vault.rawValue)),
                "hasKey":      .equals(.bool(true)),
                "hasTreasure": .equals(.bool(false))
            ],
            effects: ["hasTreasure": .set(.bool(true))]
        ))
        actions.append(BasicAction(
            name: "Escape",
            cost: 1,
            preconditions: [
                "room":        .equals(.text(Room.exit.rawValue)),
                "hasTreasure": .equals(.bool(true))
            ],
            effects: ["escaped": .set(.bool(true))]
        ))

        return actions
    }

    private var plan: GOAPPlan<BasicAction<RichWorldState>>? {
        GOAPPlanner<RichWorldState>().plan(
            from: state, goal: goal,
            actionsFor: { self.actionsFor(state: $0) }
        )
    }

    var body: some View {
        ScenarioDetail(
            title: "Dungeon Explorer",
            goalLabel: "Escape with treasure",
            goalIcon: "door.right.hand.open",
            goalTint: .purple,
            tagline: "Movement actions are generated per-state — only neighbours of the current room are emitted. Pick a starting room and watch the planner find its way through the floor plan.",
            visualizer: {
                VisualizerScreenDynamic(
                    title: "Dungeon Explorer",
                    start: state, goal: goal,
                    actionsFor: { self.actionsFor(state: $0) },
                    summarize: richSummary
                )
            }
        ) {
            VStack(alignment: .leading, spacing: 12) {
                Text("World").font(.headline)

                Picker("Current room", selection: $currentRoom) {
                    ForEach(Room.allCases, id: \.self) { room in
                        Label(room.label, systemImage: room.icon).tag(room)
                    }
                }
                .pickerStyle(.menu)

                Toggle(isOn: $hasKey) {
                    Label("Has key", systemImage: "key.fill")
                }.tint(.indigo)

                Toggle(isOn: $hasTreasure) {
                    Label("Has treasure", systemImage: "shippingbox.fill")
                }.tint(.indigo)

                Divider()

                Text("Floor plan")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                FloorPlanView(current: currentRoom)
            }
        } planContent: {
            PlanCard(
                plan: plan,
                stepLabel: { $0.name },
                stepDetail: { _ in "cost 1" }
            )
        } actionsContent: {
            // Show the static actions visible from the current state. We
            // don't try to enumerate "every possible action ever" — the
            // dynamic-set is the entire point of the scenario.
            let here = actionsFor(state: state)
            ActionLibrary(
                actions: here,
                preconditionsText: { describeConditions($0.preconditions) },
                effectsText: { describeEffects($0.effects) }
            )
        }
    }
}

/// Tiny diagram showing room layout — current room highlighted.
private struct FloorPlanView: View {
    let current: DungeonExplorerView.Room

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                roomBadge(.entry)
                arrow
                roomBadge(.hall)
                arrow
                roomBadge(.vault)
                arrow
                roomBadge(.exit)
            }
            HStack(spacing: 6) {
                Spacer().frame(width: 80)
                Image(systemName: "arrow.up.and.down").font(.caption2).foregroundStyle(.secondary)
                Spacer().frame(width: 80)
            }
            HStack(spacing: 6) {
                Spacer().frame(width: 80)
                roomBadge(.library)
                Spacer().frame(width: 200)
            }
        }
    }

    private var arrow: some View {
        Image(systemName: "arrow.left.and.right")
            .font(.caption2).foregroundStyle(.secondary)
    }

    private func roomBadge(_ room: DungeonExplorerView.Room) -> some View {
        let active = (room == current)
        return VStack(spacing: 2) {
            Image(systemName: room.icon)
                .font(.callout)
                .foregroundStyle(active ? .white : .primary)
            Text(room.label)
                .font(.caption2.weight(.medium))
                .foregroundStyle(active ? .white : .primary)
        }
        .frame(width: 70, height: 50)
        .background(
            active ? AnyShapeStyle(Color.indigo.gradient) : AnyShapeStyle(.thickMaterial),
            in: RoundedRectangle(cornerRadius: 8)
        )
    }
}
