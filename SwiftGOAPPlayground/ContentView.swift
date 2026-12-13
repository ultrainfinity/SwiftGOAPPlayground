import SwiftUI

/// Top-level scenario picker. Each card opens an interactive playground for
/// that scenario, with a "Visualize A* search" link at the bottom of every
/// detail view.
struct ContentView: View {
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Pick a scenario and watch the planner build a plan in real time. Toggle facts to see how the agent adapts. Tap **Visualize A\\* search** on any screen to see the underlying expansion log with stats and on-path highlighting.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .listRowBackground(Color.clear)
                }

                Section("Scenarios") {
                    NavigationLink {
                        HelloGOAPView()
                    } label: {
                        ScenarioRow(
                            icon: "cup.and.saucer.fill",
                            tint: .brown,
                            title: "Hello GOAP",
                            subtitle: "Two facts, two actions — the smallest possible demo."
                        )
                    }

                    NavigationLink {
                        FEARCombatView()
                    } label: {
                        ScenarioRow(
                            icon: "scope",
                            tint: .red,
                            title: "F.E.A.R. Combat",
                            subtitle: "Classic boolean world — pick up gun, load, shoot."
                        )
                    }

                    NavigationLink {
                        ResourceGatheringView()
                    } label: {
                        ScenarioRow(
                            icon: "tree.fill",
                            tint: .green,
                            title: "Resource Gathering",
                            subtitle: "Numeric goals: gather wood, build a shelter."
                        )
                    }

                    NavigationLink {
                        SurvivalView()
                    } label: {
                        ScenarioRow(
                            icon: "heart.fill",
                            tint: .pink,
                            title: "Survival Loop",
                            subtitle: "Multi-goal with max-utility selection."
                        )
                    }

                    NavigationLink {
                        DungeonExplorerView()
                    } label: {
                        ScenarioRow(
                            icon: "door.right.hand.open",
                            tint: .purple,
                            title: "Dungeon Explorer",
                            subtitle: "Dynamic action set — `actionsFor:` closure."
                        )
                    }
                }

                Section("New in SwiftGOAP 0.2") {
                    NavigationLink {
                        VaultHeistView()
                    } label: {
                        ScenarioRow(
                            icon: "shippingbox.fill",
                            tint: .orange,
                            title: "Vault Heist",
                            subtitle: "Why there is no plan — the search report."
                        )
                    }

                    NavigationLink {
                        SquadAssaultView()
                    } label: {
                        ScenarioRow(
                            icon: "person.3.fill",
                            tint: .teal,
                            title: "Squad Assault",
                            subtitle: "A plan of plans — sub-planners and recovery."
                        )
                    }

                    NavigationLink {
                        NightWatchView()
                    } label: {
                        ScenarioRow(
                            icon: "moon.stars.fill",
                            tint: .indigo,
                            title: "Night Watch",
                            subtitle: "An agent that follows its plan, tick by tick."
                        )
                    }
                }

                Section("About") {
                    Link(destination: URL(string: "https://github.com/ultrainfinity/SwiftGOAP")!) {
                        Label("SwiftGOAP on GitHub", systemImage: "link")
                    }
                    Link(destination: URL(string: "https://ultrainfinity.github.io/SwiftGOAP/")!) {
                        Label("API documentation", systemImage: "book")
                    }
                    Link(destination: URL(string: "https://github.com/ultrainfinity/SwiftGOAPPlayground")!) {
                        Label("This playground on GitHub", systemImage: "swift")
                    }
                }
            }
            .navigationTitle("SwiftGOAP")
        }
    }
}

private struct ScenarioRow: View {
    let icon: String
    let tint: Color
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(tint.gradient, in: RoundedRectangle(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

#Preview {
    ContentView()
}
