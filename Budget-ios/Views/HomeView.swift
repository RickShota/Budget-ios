import Charts
import SwiftUI

struct HomeView: View {
    @Environment(BudgetStore.self) private var store

    @State private var showNewPeriod = false
    @State private var showGenerate = false
    @State private var didCheckPrompt = false
    @State private var categoryScope: CategoryScope = .current
    @ScaledMetric(relativeTo: .largeTitle) private var heroFontSize: CGFloat = 40

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if let period = store.currentPeriod() {
                    content(for: period)
                } else {
                    emptyState
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 28)
            .readableWidth()
        }
        .background(Color.appGroupedBackground)
        .navigationTitle("概览")
        .sheet(isPresented: $showNewPeriod) {
            PeriodEditorSheet(period: nil)
        }
        .sheet(isPresented: $showGenerate) {
            GeneratePeriodsSheet()
        }
        .onAppear(perform: checkPeriodPrompt)
    }

    // MARK: - 主体

    @ViewBuilder
    private func content(for period: BudgetPeriod) -> some View {
        let today = DateX.today()
        let inPeriod = today >= period.start && today <= period.end
        let budget = store.periodBudget(period)
        let spent = store.periodSpent(period)
        let cash = store.periodRemain(period)
        let budgetRemain = store.periodBudgetRemain(period)
        let deposit = store.periodDeposit(period)
        let budgetCarry = store.periodBudgetCarry(period)
        let ratio = budget > 0 ? spent / budget : (spent > 0 ? 1 : 0)
        let barColor: Color = budgetRemain < 0 ? .red : (ratio >= 0.8 ? .orange : .accentColor)
        let daysLeft = max(1, DateX.daysBetween(today, period.end) + (inPeriod ? 1 : 0))
        let daily = max(0, budgetRemain / Double(daysLeft))
        let statusText = cash < 0 ? "已超支" : (budgetRemain < 0 ? "超出预算" : (ratio >= 0.8 ? "接近上限" : "健康"))
        let statusColor: Color = cash < 0 ? .red : (budgetRemain < 0 || ratio >= 0.8 ? .orange : .green)

        if cash < 0 {
            WarningBox(
                color: .red,
                text: "本期已超支 \(Money.string(-cash))！管住手，能不花就不花。"
            )
        } else if budgetRemain < 0 {
            WarningBox(
                color: .orange,
                text: "本期预算已超支 \(Money.string(-budgetRemain))，正在动用期初资金。"
            )
        } else if ratio >= 0.8 {
            WarningBox(
                color: .orange,
                text: "本期预算已用 \(Int((ratio * 100).rounded()))%，预算剩余 \(Money.string(budgetRemain))，接下来悠着点。"
            )
        }

        Card(highlighted: true) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("当前账期 · \(period.name)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .layoutPriority(1)
                Spacer(minLength: 2)
                if store.iCloudEnabled, store.syncState != .unavailable {
                    SyncChip(state: store.syncState)
                }
                StatusChip(text: statusText, color: statusColor)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("本期剩余")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text(Money.string(budgetRemain))
                    .font(.system(size: heroFontSize, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(budgetRemain < 0 ? Color.red : Color.primary)
                    .contentTransition(.numericText(value: budgetRemain))
                    .animation(.snappy(duration: 0.35), value: budgetRemain)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if deposit > 0 {
                    Text("含期初资金总剩余 \(Money.string(cash))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .contentTransition(.numericText(value: cash))
                        .animation(.snappy(duration: 0.35), value: cash)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }

            BarView(value: min(1, max(0, ratio)), color: barColor)

            HStack {
                Text("已花 \(Money.string(spent))")
                Spacer()
                Text("本期预算 \(Money.string(budget))")
            }
            .font(.footnote)
            .foregroundStyle(.secondary)

            if budgetCarry != 0 {
                HStack(spacing: 4) {
                    Image(systemName: budgetCarry > 0 ? "arrow.turn.down.right" : "exclamationmark.triangle")
                    Text(budgetCarry > 0
                         ? "预算含上期结余 \(Money.string(budgetCarry))"
                         : "预算已扣上期超支 \(Money.string(-budgetCarry))")
                }
                .font(.caption)
                .foregroundStyle(budgetCarry > 0 ? Color.secondary : Color.red)
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            HStack(spacing: 10) {
                StatCell(
                    title: inPeriod ? "日均可用（预算）" : "距开始",
                    value: inPeriod ? "\(Money.string(daily))/天" : period.start,
                    symbol: inPeriod ? "gauge.medium" : "hourglass"
                )
                StatCell(
                    title: inPeriod ? "剩余天数" : "账期区间",
                    value: inPeriod ? "\(daysLeft) 天" : period.end,
                    symbol: "calendar"
                )
            }
        }
        .staggeredAppear(0)

        if today >= period.start {
            rateSection(for: period)
        }

        categorySection(for: period)
    }

    // MARK: - 消费速率

    @ViewBuilder
    private func rateSection(for period: BudgetPeriod) -> some View {
        let info = store.rateInfo(period)
        let over = info.projected < 0
        let keepPerDay = info.left > 0 ? max(0, info.remain / Double(info.left)) : 0

        SectionTitle("消费速率")

        Card {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("日均花销")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(Money.string(info.perDay))
                    .font(.headline)
                    .monospacedDigit()
                    .foregroundStyle(over ? Color.red : Color.green)
                Text("/ 期望 \(Money.string(info.expectPerDay))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            RateBar(
                spent: info.spentPct / 100,
                time: info.timePct / 100,
                over: over
            )

            HStack {
                Text("时间已过 \(Int(info.timePct.rounded()))%（\(info.passed)/\(info.total) 天）")
                Spacer()
                Text("花费已用 \(Int(min(100, info.spentPct).rounded()))%")
            }
            .font(.footnote)
            .foregroundStyle(.secondary)

            if over {
                WarningBox(
                    color: .red,
                    text: "照这个速度，本账期结束预算将超支 \(Money.string(-info.projected))。"
                        + (info.left > 0
                           ? "剩余 \(info.left) 天，每天控制在 \(Money.string(keepPerDay)) 以内才能守住预算。"
                           : "本期已结束。")
                )
            } else {
                WarningBox(
                    color: .green,
                    text: "照这个速度，本账期结束预算预计还剩 \(Money.string(info.projected))"
                        + (info.left > 0
                           ? "，剩余 \(info.left) 天平均每天可花 \(Money.string(keepPerDay))。"
                           : "。")
                )
            }
        }
        .staggeredAppear(1)
    }

    // MARK: - 分类统计

    @ViewBuilder
    private func categorySection(for period: BudgetPeriod) -> some View {
        let stats = store.categoryStats(for: period, scope: categoryScope)
        let total = stats.reduce(0) { $0 + $1.amount }
        let isCurrent = categoryScope == .current
        let totalTitle = isCurrent ? "本期支出" : "累计支出"

        SectionTitle("分类统计")

        Card {
            Picker("统计范围", selection: $categoryScope) {
                ForEach(CategoryScope.allCases) { scope in
                    Text(scope.title).tag(scope)
                }
            }
            .pickerStyle(.segmented)
            .sensoryFeedback(.selection, trigger: categoryScope)

            if stats.isEmpty {
                Text(isCurrent ? "本期还没有支出记录" : "还没有支出记录")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            } else {
                Chart(stats) { stat in
                    SectorMark(
                        angle: .value("金额", stat.amount),
                        innerRadius: .ratio(0.62),
                        angularInset: 1.5
                    )
                    .cornerRadius(3)
                    .foregroundStyle(Categories.color(for: stat.cat))
                }
                .chartLegend(.hidden)
                .frame(height: 190)
                .animation(.spring(response: 0.55, dampingFraction: 0.85), value: categoryScope)
                .overlay {
                    VStack(spacing: 2) {
                        Text(totalTitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(Money.string(total))
                            .font(.headline.weight(.bold))
                            .monospacedDigit()
                            .contentTransition(.numericText(value: total))
                            .animation(.snappy(duration: 0.35), value: total)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 24)
                }
                .accessibilityLabel(isCurrent ? "本期分类支出扇形图" : "累计分类支出扇形图")

                VStack(spacing: 10) {
                    ForEach(stats) { stat in
                        HStack(spacing: 8) {
                            Circle()
                                .fill(Categories.color(for: stat.cat))
                                .frame(width: 8, height: 8)
                            Text(stat.cat)
                                .font(.subheadline)
                            Spacer()
                            Text(Money.string(stat.amount))
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                            Text("\(Int((stat.amount / total * 100).rounded()))%")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(width: 36, alignment: .trailing)
                        }
                    }
                }
            }
        }
        .staggeredAppear(2)
    }

    // MARK: - 空状态

    private var emptyState: some View {
        ContentUnavailableView {
            Label("还没有账期", systemImage: "calendar.badge.plus")
        } description: {
            Text("创建一个账期，填入收入和固定支出，就能开始管理预算。")
        } actions: {
            Button("创建第一个账期") {
                showNewPeriod = true
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(.top, 40)
    }

    // MARK: - 账期遗漏提醒

    /// 今天不在任何账期内、且模板里有收入时，引导用户按模板生成账期
    private func checkPeriodPrompt() {
        guard !didCheckPrompt else { return }
        didCheckPrompt = true
        let list = store.sortedPeriods
        let today = DateX.today()
        guard let first = list.first,
              first.start <= today,
              !list.contains(where: { today >= $0.start && today <= $0.end }),
              store.db.rules.contains(where: { $0.type == .income }) else {
            return
        }
        store.showToast("今天不在任何账期内，建议按模板生成")
        Task {
            try? await Task.sleep(for: .milliseconds(600))
            showGenerate = true
        }
    }
}
