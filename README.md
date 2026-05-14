# SwiftGOAPPlayground

An interactive iOS / iPadOS playground that visualises how [SwiftGOAP](https://github.com/ultrainfinity/SwiftGOAP) — the first Swift implementation of Goal-Oriented Action Planning — actually works. Toggle facts, watch the planner rewire the plan in real time, switch goal-selection strategies, and see why GOAP-based AI adapts where finite-state machines break.

## What's inside

Three scenarios, each demonstrating a different feature of SwiftGOAP:

- **F.E.A.R. Combat** — the canonical Jeff Orkin example with `BooleanWorldState`. Pick up a gun, load it, optionally take cover, shoot. Flip *Has gun* off and watch a four-step plan materialise; flip *At cover* on and the planner swaps in a cheaper "snipe from cover" action.
- **Resource Gathering** — `RichWorldState` with numeric facts. Set "Wood ≥ 5" as a goal and watch the agent figure out whether to buy an axe, walk to the forest, and chop, or just forage if cheaper.
- **Survival Loop** — three competing goals (hunger, thirst, fatigue) with dynamic priorities. Switch between `.priority` and `.maxUtility` selection strategies and compare the choices the planner makes.

Each scenario has three panels:
- **World** — toggles, steppers, sliders for the current state.
- **Plan** — the live `GOAPPlan` with step count, total cost, and the action sequence.
- **Action library** — every action available to the planner, with preconditions, effects, and cost spelled out.

Plans recompute on every state change. No "run planning" button — the search is fast enough (microseconds) to do on every edit.

## Running

### In Xcode 15+

```bash
git clone https://github.com/ultrainfinity/SwiftGOAPPlayground.git
cd SwiftGOAPPlayground
open Package.swift
```

Pick an iOS Simulator and ⌘R. Resolves `SwiftGOAP` from GitHub automatically on first build.

### In Swift Playgrounds on iPad

The project uses the `.iOSApplication` SPM product type, so it opens natively in Swift Playgrounds 4.x. Clone to a folder synced with iCloud Drive, then open the directory in Swift Playgrounds.

### Requirements

- iOS 16.0+ / iPadOS 16.0+
- Xcode 15+ (or Swift Playgrounds 4.x)
- Swift 5.7+

## How it's wired up

```
Package.swift
└── depends on github.com/ultrainfinity/SwiftGOAP v0.1.0+

Sources/SwiftGOAPPlayground/
├── SwiftGOAPPlaygroundApp.swift    # @main
├── ContentView.swift               # scenario picker
├── Scenarios/
│   ├── FEARCombat.swift            # BooleanWorldState
│   ├── ResourceGathering.swift     # RichWorldState + numeric goal
│   └── Survival.swift              # multi-goal + GoalSelectionStrategy
└── Views/
    ├── ScenarioDetail.swift        # shared layout
    ├── PlanCard.swift              # plan timeline display
    └── ActionLibrary.swift         # action reference list
```

Each scenario view holds its own `@State` for the world, derives the plan as a computed property (`var plan: GOAPPlan<…>? { planner.plan(...) }`), and re-renders when SwiftUI invalidates. The planner is stateless and cheap to construct per-render — no caching needed.

## Extending

Adding your own scenario takes about 50 lines of Swift:

1. Create `Sources/SwiftGOAPPlayground/Scenarios/MyThing.swift`.
2. Declare your facts (an `Int`-backed enum for `BooleanWorldState`, or string keys for `RichWorldState`).
3. Build a `[BasicAction<…>]` array.
4. Wrap it in a `View` that:
   - Owns `@State` for each fact
   - Computes `plan` as `GOAPPlanner<…>().plan(...)`
   - Returns a `ScenarioDetail { worldContent } planContent: { … } actionsContent: { … }`
5. Add a `NavigationLink` to `ContentView.swift`.

That's the whole pattern. The shared views handle layout and rendering; you only write domain logic.

## License

MIT — see [LICENSE](LICENSE).

## See also

- [ultrainfinity/SwiftGOAP](https://github.com/ultrainfinity/SwiftGOAP) — the library this playground demonstrates.
- [SwiftGOAP DocC documentation](https://ultrainfinity.github.io/SwiftGOAP/) — generated API reference.
- Jeff Orkin, [*Three States and a Plan: The A.I. of F.E.A.R.*](https://alumni.media.mit.edu/~jorkin/goap.html) — the original GOAP paper.
