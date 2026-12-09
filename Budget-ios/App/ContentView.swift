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
                HStack(spacing: 8) {
                    Image(systemName: "info.circle.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Brand.accent)
                        .symbolEffect(.bounce, value: text)
                    Text(text)
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.primary)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .glassEffect(.regular.tint(Brand.accent.opacity(0.10)), in: Capsule())
                .shadow(color: .black.opacity(0.14), radius: 18, y: 6)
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
