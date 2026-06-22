import SwiftUI

/// ホーム画面。3タップ以内でおすすめセットに到達できるようにする。
struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var premium: PremiumStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header

                    sceneSection
                    toolSection
                    personalSection
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("メシナビ")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("コンビニ健康メシナビ")
                .font(.title.bold())
            Text("コンビニ飯でも、選び方は変えられる。")
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
            Text("今、何を選びますか？")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var sceneSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("シーンから選ぶ")
            ForEach(MealScene.allCases) { scene in
                NavigationLink(value: Route.scene(scene)) {
                    BigMenuButton(title: scene.label, systemImage: scene.systemImage)
                }
                .buttonStyle(.plain)
            }
        }
        .navigationDestination(for: Route.self) { route in
            route.destination
        }
    }

    private var toolSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("調べる・置き換える")
            NavigationLink(value: Route.liveJudge) {
                BigMenuButton(title: "コンビニで選ぶ（カゴ判定）", systemImage: "cart.badge.plus", tint: Theme.accent)
            }
            .buttonStyle(.plain)
            NavigationLink(value: Route.nutritionScan) {
                BigMenuButton(title: "栄養成分を撮って判定", systemImage: "doc.text.viewfinder", tint: .teal)
            }
            .buttonStyle(.plain)
            NavigationLink(value: Route.symptom) {
                BigMenuButton(title: "症状から食材を探す", systemImage: "heart.text.square", tint: .red,
                              showProBadge: !premium.isUnlocked(.symptom))
            }
            .buttonStyle(.plain)
            NavigationLink(value: Route.judge) {
                BigMenuButton(title: "食品判定", systemImage: "checklist", tint: .orange)
            }
            .buttonStyle(.plain)
            NavigationLink(value: Route.replacement) {
                BigMenuButton(title: "置き換え提案", systemImage: "arrow.left.arrow.right", tint: .blue)
            }
            .buttonStyle(.plain)
        }
    }

    private var personalSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("自分の記録・設定")
            NavigationLink(value: Route.mealLog) {
                BigMenuButton(title: "食事記録（カレンダー）", systemImage: "calendar", tint: .green)
            }
            .buttonStyle(.plain)
            NavigationLink(value: Route.favorites) {
                BigMenuButton(title: "お気に入り", systemImage: "star.fill", tint: .yellow)
            }
            .buttonStyle(.plain)
            NavigationLink(value: Route.healthMemo) {
                BigMenuButton(title: "健診メモ", systemImage: "doc.text", tint: .pink)
            }
            .buttonStyle(.plain)
            NavigationLink(value: Route.settings) {
                BigMenuButton(title: "設定", systemImage: "gearshape", tint: .gray)
            }
            .buttonStyle(.plain)
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.headline)
            .foregroundStyle(Theme.textSecondary)
    }
}

/// ホームからの遷移先
enum Route: Hashable {
    case scene(MealScene)
    case liveJudge
    case nutritionScan
    case symptom
    case judge
    case replacement
    case mealLog
    case mealReview
    case favorites
    case healthMemo
    case healthTrend
    case settings

    @ViewBuilder var destination: some View {
        switch self {
        case .scene(let scene): SceneSetListView(scene: scene)
        case .liveJudge: LiveJudgeView()
        case .nutritionScan: NutritionScanView()
        case .symptom: PremiumGate(feature: .symptom) { SymptomGuideView() }
        case .judge: FoodJudgeView()
        case .replacement: ReplacementView()
        case .mealLog: MealLogView()
        case .mealReview: PremiumGate(feature: .mealReview) { MealReviewView() }
        case .favorites: FavoritesView()
        case .healthMemo: HealthMemoView()
        case .healthTrend: PremiumGate(feature: .healthTrend) { HealthTrendView() }
        case .settings: SettingsView()
        }
    }
}
