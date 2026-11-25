import SwiftUI

struct ContentView: View {
    @Environment(BudgetStore.self) private var store

    var body: some View {
        @Bindable var store = store

        TabView(selection: $store.selectedTab) {
            Tab("概览", systemImage: "house.fill", value: AppTab.home) {
                NavigationStack { HomeView() }
            }
            Tab("记一笔", systemImage: "plus.circle.fill", value: AppTab.add) {
                NavigationStack { AddEntryView() }
            }
            Tab("账期", systemImage: "calendar", value: AppTab.periods) {
                NavigationStack { PeriodsView() }
            }
            Tab("设置", systemImage: "gearshape.fill", value: AppTab.settings) {
                NavigationStack { SettingsView() }
            }
        }
        .tabBarMinimizeBehavior(.never)
        .overlay(alignment: .bottom) {
            ToastView()
        }
        .environment(\.locale, Locale(identifier: "zh_CN"))
        .task {
            await store.syncOnLaunch()
        }
    }
}

// MARK: - Toast

struct ToastView: View {
    @Environment(BudgetStore.self) private var store

    var body: some View {
        Group {
            if let text = store.toastText {
                Text(text)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .foregroundStyle(Color.appSystemBackground)
                    .background(Color.primary, in: Capsule())
                    .padding(.horizontal, 24)
                    .padding(.bottom, bottomPadding)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy(duration: 0.22), value: store.toastText)
        .allowsHitTesting(false)
    }

    private var bottomPadding: CGFloat {
        74
    }
}

#Preview {
    ContentView()
        .environment(BudgetStore())
        .tint(.blue)
}
