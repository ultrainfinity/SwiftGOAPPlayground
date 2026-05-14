import SwiftUI

/// Top-level scenario picker. Each card opens an interactive playground for
/// that scenario.
struct ContentView: View {
    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Pick a scenario and watch the planner build a plan in real time. Toggle facts to see how the agent adapts.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .listRowBackground(Color.clear)
                }

                Section("Scenarios") {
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
                }

                Section("About") {
                    Link(destination: URL(string: "https://github.com/ultrainfinity/SwiftGOAP")!) {
                        Label("SwiftGOAP on GitHub", systemImage: "link")
                    }
                    Link(destination: URL(string: "https://ultrainfinity.github.io/SwiftGOAP/")!) {
                        Label("API documentation", systemImage: "book")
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
