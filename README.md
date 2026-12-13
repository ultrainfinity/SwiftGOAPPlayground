# SwiftGOAPPlayground

An interactive iOS / iPadOS app that visualises how [SwiftGOAP](https://github.com/ultrainfinity/SwiftGOAP) — the first Swift implementation of Goal-Oriented Action Planning — actually works. Toggle facts, watch the planner rewire the plan in real time, switch goal-selection strategies, and see why GOAP-based AI adapts where finite-state machines break.

## What's inside

**Eight scenarios**, each demonstrating a different feature of SwiftGOAP:

- **Hello GOAP** — the smallest possible demo. Two facts, two actions, one goal. The "if you understand this, you understand GOAP" starter.
- **F.E.A.R. Combat** — the canonical Jeff Orkin example with `BooleanWorldState`. Pick up a gun, load it, optionally take cover, shoot. Flip *Has gun* off and watch a four-step plan materialise; flip *At cover* on and the planner swaps in a cheaper "snipe from cover" action.
- **Resource Gathering** — `RichWorldState` with numeric facts, declared as an enum that says what kind of value each fact holds. Set "Wood ≥ 5" as a goal and watch the agent figure out whether to buy an axe, walk to the forest, and chop, or just forage if cheaper.
- **Survival Loop** — three competing goals (hunger, thirst, fatigue) with dynamic priorities. Switch between `.priority` and `.maxUtility` selection strategies and compare the choices the planner makes.
- **Dungeon Explorer** — uses SwiftGOAP's `actionsFor:` closure. "Walk to room X" actions are generated **per-state** based on the current room's neighbours — no precomputed action grid.

Three more show what SwiftGOAP 0.2 added:

- **Vault Heist** — `GOAPPlanner.search` and its `GOAPSearchReport`. Where `plan` answers "no plan" with `nil`, the report says whether the goal is out of reach or the search ran out of budget, how much work it did, how near it got and which actions never applied. Take the radio away and the thief reaches the loot and can go no further; squeeze the budget and the search stops short.
- **Squad Assault** — hierarchical planning. To the top level "Engage" is one action; a `GOAPSubPlanner` expands it when the plan gets there, and "Arm" inside it is a sub-planner in turn. The plan is shown as a tree, next to what the top level thought it was getting. Jam the gun with no knife at hand and the expansion fails with a `GOAPHierarchyError`; switch recovery on and the level above plans around it.
- **Night Watch** — `GOAPAgent`, the execution layer. A guard with three goals to keep is stepped tick by tick: put the lamp out and watch one search carry a four-step errand; bring an intruder in while the guard is walking and the more important goal takes over; report an action as failed and the agent leaves it out of its plans until the ban runs out. Every update is logged the way the agent describes it.

Each scenario has four panels:
- **World** — toggles, steppers, sliders for the current state.
- **Plan** — the live `GOAPPlan` with step count, total cost, and the action sequence.
- **A\* search visualizer** — a navigation link at the bottom of every scenario takes you to a chronological log of every state the planner expanded, with stats (expansions, max frontier size, closed-set size, wall-clock time), parent links, and on-path highlighting. **The point: make A\* not magic.**
- **Action library** — every action available to the planner, with preconditions, effects, and cost spelled out.

Plans recompute on every state change — no "run planning" button. The search is fast enough (microseconds) to do on every edit. Night Watch is the one exception: an agent lives in time, so it has a Step button.

### A\* search visualizer

The visualizer is built on a `TracedPlanner` — the algorithm of `GOAPPlanner` written out again (A\* with a closed set and reopen-on-better-g) so that it can record every event:

- `start` — initial state enqueued
- `enqueued` — successor relaxed (gScore improved)
- `reopened` — closed state re-entered after a strictly cheaper path was found
- `expanded` — state dequeued and its successors generated
- `goal!` — search terminated on a state satisfying the goal
- `no plan` — frontier exhausted without finding the goal

Each row shows g-score, f-score, depth, parent index, and a compact state summary. Rows on the final plan path are highlighted; dead ends are dimmed. Useful for: explaining the cost of an inadmissible heuristic, debugging surprise re-expansions, comparing scenario complexity.

Since 0.2.0 the library can report on a search itself: `GOAPPlanner.search` returns a `GOAPSearchReport` with the plan or the reason there is none, and statistics. It gives totals, not the event log, which is why the playground keeps a planner of its own. The two agree on the cost of the plan; the visualizer's count of expansions is one more than the report's `expandedNodes`, which leaves out the goal state, and can differ by another state or two where states tie on f-score.

## Running

```bash
git clone https://github.com/ultrainfinity/SwiftGOAPPlayground.git
cd SwiftGOAPPlayground
open SwiftGOAPPlayground.xcodeproj
```

In Xcode:

1. Top of the window, next to the ▶ Run button, click the **destination** dropdown.
2. Pick any **iOS Simulator** (iPhone 16 Pro works fine).
3. Hit **⌘R**.

First build takes ~30 seconds while Xcode resolves the SwiftGOAP dependency from GitHub. Subsequent runs are instant.

### Requirements

- Xcode 16+ (Xcode 27 tested): SwiftGOAP 0.2.0 needs the Swift 6.0 toolchain
- iOS 16.0+ Simulator or device

## How it's wired up

```
SwiftGOAPPlayground/
├── SwiftGOAPPlayground.xcodeproj     # Generated by xcodegen from project.yml
├── project.yml                       # xcodegen spec — regenerate proj if needed
├── SwiftGOAPPlayground/              # App sources
│   ├── SwiftGOAPPlaygroundApp.swift  # @main
│   ├── ContentView.swift             # scenario picker (8 entries)
│   ├── Models/
│   │   └── TracedPlanner.swift       # A* with per-step trace recording
│   ├── Scenarios/
│   │   ├── HelloGOAP.swift           # 2 facts, 2 actions, 1 goal
│   │   ├── FEARCombat.swift          # BooleanWorldState
│   │   ├── ResourceGathering.swift   # RichWorldState + numeric goal
│   │   ├── Survival.swift            # multi-goal + GoalSelectionStrategy
│   │   ├── DungeonExplorer.swift     # actionsFor: dynamic action set
│   │   ├── VaultHeist.swift          # search + GOAPSearchReport
│   │   ├── SquadAssault.swift        # sub-planners, planHierarchically
│   │   └── NightWatch.swift          # GOAPAgent, stepped by hand
│   ├── Views/
│   │   ├── ScenarioDetail.swift      # shared layout shell
│   │   ├── PlanCard.swift            # plan timeline display
│   │   ├── ActionLibrary.swift       # action reference list
│   │   ├── VisualizerScreen.swift    # runs TracedPlanner, renders TraceView
│   │   └── TraceView.swift           # stats card + chronological event log
│   ├── Assets.xcassets/              # AccentColor + AppIcon
│   └── Preview Content/              # SwiftUI #Preview assets
└── README.md
```

SwiftGOAP is added as a **Swift Package Manager dependency** via Xcode — `File > Add Package Dependencies > URL: https://github.com/ultrainfinity/SwiftGOAP.git, from 0.2.0`. No manual cloning, no submodules.

Each scenario view holds its own `@State` for the world, derives the plan as a computed property (`var plan: GOAPPlan<…>? { planner.plan(...) }`), and re-renders when SwiftUI invalidates. The planner is stateless and cheap to construct per-render — no caching needed.

## Regenerating the Xcode project

The `.xcodeproj` is checked in for one-click cloning, but if you need to regenerate it (e.g. after restructuring sources):

```bash
brew install xcodegen
xcodegen generate
```

This rewrites `SwiftGOAPPlayground.xcodeproj` from `project.yml`. Safe to do anytime.

## Extending

Adding your own scenario takes about 50 lines of Swift:

1. Create `SwiftGOAPPlayground/Scenarios/MyThing.swift`.
2. Declare your facts as an `Int`-backed enum. For `RichWorldState` the enum conforms to `RichFact`: it says what kind each fact is (`.bool`, `.number`, `.text`) and has one line, `static let schema = RichSchema<MyFact>()`.
3. Build a `[BasicAction<…>]` array, once, as a `static let`: conditions and effects are resolved when an action is made.
4. Wrap it in a `View` that:
   - Owns `@State` for each fact
   - Computes `plan` as `GOAPPlanner<…>().plan(...)`
   - Returns a `ScenarioDetail { worldContent } planContent: { … } actionsContent: { … }`
5. Add a `NavigationLink` to `ContentView.swift`.
6. Add the file to the Xcode project: drag it into the Scenarios group, or run `xcodegen generate`.

That's the whole pattern. The shared views handle layout and rendering; you only write domain logic.

## License

MIT — see [LICENSE](LICENSE).

## See also

- [ultrainfinity/SwiftGOAP](https://github.com/ultrainfinity/SwiftGOAP) — the library this playground demonstrates.
- [SwiftGOAP DocC documentation](https://ultrainfinity.github.io/SwiftGOAP/) — generated API reference.
- Jeff Orkin, [*Three States and a Plan: The A.I. of F.E.A.R.*](https://alumni.media.mit.edu/~jorkin/goap.html) — the original GOAP paper.
