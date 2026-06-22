import Foundation
import SwiftUI

/// 端末内保存のみのアプリ状態。UserDefaultsにJSONで保存する（サーバー・ログインなし）。
@MainActor
final class AppState: ObservableObject {
    private let defaults = UserDefaults.standard

    private enum Keys {
        static let consent = "hasAgreedConsent"
        static let goals = "userGoals"
        static let favorites = "favoriteSets"
        static let memos = "healthMemos"
        static let largeText = "useLargeText"
        static let mealLogs = "mealLogs"
    }

    @Published var hasAgreedConsent: Bool {
        didSet { defaults.set(hasAgreedConsent, forKey: Keys.consent) }
    }

    @Published var goals: Set<UserGoal> {
        didSet { saveGoals() }
    }

    @Published var favorites: [FavoriteSet] {
        didSet { save(favorites, forKey: Keys.favorites) }
    }

    @Published var healthMemos: [HealthMemo] {
        didSet { save(healthMemos, forKey: Keys.memos) }
    }

    @Published var useLargeText: Bool {
        didSet { defaults.set(useLargeText, forKey: Keys.largeText) }
    }

    @Published var mealLogs: [MealLog] {
        didSet { save(mealLogs, forKey: Keys.mealLogs) }
    }

    init() {
        self.hasAgreedConsent = defaults.bool(forKey: Keys.consent)
        self.useLargeText = defaults.bool(forKey: Keys.largeText)

        if let raw = defaults.array(forKey: Keys.goals) as? [String] {
            self.goals = Set(raw.compactMap { UserGoal(rawValue: $0) })
        } else {
            self.goals = []
        }
        self.favorites = AppState.decode([FavoriteSet].self, from: defaults.data(forKey: Keys.favorites)) ?? []
        self.healthMemos = AppState.decode([HealthMemo].self, from: defaults.data(forKey: Keys.memos)) ?? []
        self.mealLogs = AppState.decode([MealLog].self, from: defaults.data(forKey: Keys.mealLogs)) ?? []
    }

    // MARK: - 食事記録

    /// 指定日の記録（食事区分順）
    func mealLogs(on day: Date) -> [MealLog] {
        let cal = Calendar.current
        return mealLogs
            .filter { cal.isDate($0.date, inSameDayAs: day) }
            .sorted { $0.mealType.order < $1.mealType.order }
    }

    /// 記録がある日（日単位に正規化した集合）
    var loggedDays: Set<DateComponents> {
        let cal = Calendar.current
        return Set(mealLogs.map { cal.dateComponents([.year, .month, .day], from: $0.date) })
    }

    func hasLog(on day: Date) -> Bool {
        let cal = Calendar.current
        return mealLogs.contains { cal.isDate($0.date, inSameDayAs: day) }
    }

    func upsertMealLog(_ log: MealLog) {
        var normalized = log
        normalized.date = Calendar.current.startOfDay(for: log.date)
        if let idx = mealLogs.firstIndex(where: { $0.id == log.id }) {
            mealLogs[idx] = normalized
        } else {
            mealLogs.append(normalized)
        }
    }

    func removeMealLog(_ log: MealLog) {
        mealLogs.removeAll { $0.id == log.id }
    }

    // MARK: - お気に入り

    func addFavorite(_ favorite: FavoriteSet) {
        favorites.insert(favorite, at: 0)
    }

    func removeFavorite(_ favorite: FavoriteSet) {
        favorites.removeAll { $0.id == favorite.id }
    }

    func isFavorited(foodIds: [String]) -> Bool {
        let target = Set(foodIds)
        return favorites.contains { Set($0.foodItemIds) == target }
    }

    func toggleFavorite(from set: MealSet) {
        if let existing = favorites.first(where: { Set($0.foodItemIds) == Set(set.foodItemIds) }) {
            removeFavorite(existing)
        } else {
            addFavorite(FavoriteSet(title: set.title, foodItemIds: set.foodItemIds, scene: set.scene, rating: set.rating))
        }
    }

    // MARK: - 健診メモ

    func upsertMemo(_ memo: HealthMemo) {
        if let idx = healthMemos.firstIndex(where: { $0.id == memo.id }) {
            healthMemos[idx] = memo
        } else {
            healthMemos.insert(memo, at: 0)
        }
        healthMemos.sort { $0.date > $1.date }
    }

    func removeMemo(_ memo: HealthMemo) {
        healthMemos.removeAll { $0.id == memo.id }
    }

    // MARK: - 永続化ヘルパ

    private func saveGoals() {
        defaults.set(goals.map { $0.rawValue }, forKey: Keys.goals)
    }

    private func save<T: Encodable>(_ value: T, forKey key: String) {
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        }
    }

    private static func decode<T: Decodable>(_ type: T.Type, from data: Data?) -> T? {
        guard let data else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }
}
