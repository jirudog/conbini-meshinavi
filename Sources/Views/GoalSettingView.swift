import SwiftUI

/// 目的設定画面（複数選択）。設定からいつでも変更できる。
struct GoalSettingView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("気になることを選んでください（複数選択できます）。選んだ内容は食品の提案や説明の参考になります。")
                    .font(.callout)
                    .foregroundStyle(Theme.textSecondary)

                ForEach(UserGoal.allCases) { goal in
                    let isOn = appState.goals.contains(goal)
                    Button {
                        toggle(goal)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: goal.systemImage)
                                .font(.title3)
                                .frame(width: 30)
                                .foregroundStyle(isOn ? .white : Theme.accent)
                            Text(goal.label)
                                .font(.title3.weight(.medium))
                                .foregroundStyle(isOn ? .white : Theme.textPrimary)
                                .multilineTextAlignment(.leading)
                            Spacer()
                            Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(isOn ? .white : .secondary)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                                .fill(isOn ? Theme.accent : Theme.card)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("目的設定")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func toggle(_ goal: UserGoal) {
        if appState.goals.contains(goal) { appState.goals.remove(goal) }
        else { appState.goals.insert(goal) }
    }
}
