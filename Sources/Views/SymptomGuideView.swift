import SwiftUI

/// 症状（目的）に合わせて「食べていい食材」「控えたい食材」を提案する画面。
struct SymptomGuideView: View {
    @EnvironmentObject var appState: AppState
    @State private var selected: UserGoal?

    private let store = DataStore.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("気になる症状を選ぶと、コンビニ食だけでなく一般的な食材も含めて、食べていい食材と控えたい食材を提案します。")
                    .font(.callout)
                    .foregroundStyle(Theme.textSecondary)

                symptomPicker

                if let goal = selected {
                    guide(for: goal)
                } else {
                    Text("上から症状を選んでください。")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 30)
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("症状から探す")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if selected == nil { selected = appState.goals.first ?? .triglyceride }
        }
    }

    private var symptomPicker: some View {
        FlowLayout(spacing: 8) {
            ForEach(UserGoal.allCases) { goal in
                let isOn = selected == goal
                Button {
                    selected = goal
                } label: {
                    Text(goal.label)
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(isOn ? Theme.accent : Color(.tertiarySystemBackground)))
                        .foregroundStyle(isOn ? .white : Theme.textPrimary)
                        .overlay(Capsule().stroke(Color(.separator), lineWidth: isOn ? 0 : 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private func guide(for goal: UserGoal) -> some View {
        let recommended = store.symptomEngine.recommended(for: goal)
        let avoid = store.symptomEngine.toAvoid(for: goal)

        // ひとことアドバイス
        VStack(alignment: .leading, spacing: 6) {
            Label("ポイント", systemImage: "lightbulb.fill").font(.headline).foregroundStyle(.orange)
            Text(store.symptomEngine.tip(for: goal))
                .font(.callout).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))

        // 食べていい食材（カテゴリ別）
        sectionHeader("食べていい食材", systemImage: "checkmark.circle.fill", color: Rating.recommend.color, count: recommended.count)
        let grouped = Dictionary(grouping: recommended, by: { $0.category })
        ForEach(FoodCategory.allCases) { cat in
            if let items = grouped[cat], !items.isEmpty {
                categoryCard(cat: cat, items: items, goal: goal)
            }
        }

        // 控えたい食材
        if !avoid.isEmpty {
            sectionHeader("控えたい食材", systemImage: "exclamationmark.triangle.fill", color: Rating.avoid.color, count: avoid.count)
            VStack(alignment: .leading, spacing: 10) {
                ForEach(avoid.prefix(20)) { food in
                    HStack(spacing: 10) {
                        Image(systemName: "circle.fill").font(.system(size: 7)).foregroundStyle(food.defaultRating.color)
                        Text(food.name).font(.body)
                        Spacer()
                        if let src = food.source { Text(src.label).font(.caption2).foregroundStyle(.tertiary) }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
        }

        Text("※ 食材の量や頻度、持病・服薬との関係は、医師・管理栄養士にご相談ください。栄養成分は商品により異なります。")
            .font(.caption2).foregroundStyle(.tertiary)
            .padding(.top, 4)
    }

    private func categoryCard(cat: FoodCategory, items: [FoodItem], goal: UserGoal) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(cat.label, systemImage: cat.systemImage)
                .font(.subheadline.bold())
                .foregroundStyle(Theme.accent)
            ForEach(items) { food in
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(food.name).font(.body.weight(.medium))
                        Spacer()
                        if let src = food.source { Text(src.label).font(.caption2).foregroundStyle(.tertiary) }
                    }
                    Text(store.symptomEngine.reason(food, for: goal))
                        .font(.caption).foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.corner))
    }

    private func sectionHeader(_ title: String, systemImage: String, color: Color, count: Int) -> some View {
        HStack {
            Label(title, systemImage: systemImage).font(.title3.bold()).foregroundStyle(color)
            Spacer()
            Text("\(count)件").font(.caption).foregroundStyle(.secondary)
        }
        .padding(.top, 6)
    }
}
