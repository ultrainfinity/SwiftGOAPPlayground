import SwiftUI
import SwiftGOAP

/// What the explorer knows: which room it is in, as text, and three flags.
enum DungeonFact: Int, RichFact {
    case room, hasKey, hasTreasure, escaped

    var kind: FactKind {
        switch self {
        case .room:                           return .text
        case .hasKey, .hasTreasure, .escaped: return .bool
        }
    }

    static let schema = RichSchema<DungeonFact>()
}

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

    typealias World = RichWorldState<DungeonFact>

    static func world(room: Room, hasKey: Bool, hasTreasure: Bool) -> World {
        [
            .room:        .text(room.rawValue),
            .hasKey:      .bool(hasKey),
            .hasTreasure: .bool(hasTreasure),
            .escaped:     false
        ]
    }

    // World state derived from @State.
    private var state: World {
        Self.world(room: currentRoom, hasKey: hasKey, hasTreasure: hasTreasure)
    }

    static let goal: RichConditions<DungeonFact> = [.escaped: true]

    /// "Walk to X" for every room, made once. Conditions and effects are
    /// resolved to places in the state when an action is created, so a
    /// generator that is called on every search node hands out actions it
    /// already has instead of building them again.
    private static let walks: [Room: [BasicAction<World>]] = Dictionary(
        uniqueKeysWithValues: Room.allCases.map { here in
            (here, (adjacency[here] ?? []).map { neighbor in
                BasicAction(
                    name: "Walk to \(neighbor.label)",
                    cost: 1,
                    preconditions: [.room: .equals(.text(here.rawValue))],
                    effects:       [.room: .set(.text(neighbor.rawValue))]
                )
            })
        }
    )

    /// State-invariant actions: only relevant in specific rooms but offered
    /// every time. The planner filters by preconditions.
    private static let everywhere: [BasicAction<World>] = [
        BasicAction(
            name: "Pick up key",
            cost: 1,
            preconditions: [.room: .equals(.text(Room.library.rawValue)), .hasKey: false],
            effects: [.hasKey: true]
        ),
        BasicAction(
            name: "Take treasure",
            cost: 1,
            preconditions: [
                .room:        .equals(.text(Room.vault.rawValue)),
                .hasKey:      true,
                .hasTreasure: false
            ],
            effects: [.hasTreasure: true]
        ),
        BasicAction(
            name: "Escape",
            cost: 1,
            preconditions: [.room: .equals(.text(Room.exit.rawValue)), .hasTreasure: true],
            effects: [.escaped: true]
        ),
    ]

    /// Dynamic action generator — called by SwiftGOAP on every search node.
    /// Movement: one action per room adjacent to the one the state is in.
    static func actionsFor(state: World) -> [BasicAction<World>] {
        let here = Room(rawValue: state.text(.room) ?? Room.entry.rawValue)
        return (here.flatMap { walks[$0] } ?? []) + everywhere
    }

    private var plan: GOAPPlan<BasicAction<World>>? {
        GOAPPlanner<World>().plan(
            from: state, goal: Self.goal,
            actionsFor: Self.actionsFor(state:)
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
                    start: state, goal: Self.goal,
                    actionsFor: Self.actionsFor(state:),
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
            let here = Self.actionsFor(state: state)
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
