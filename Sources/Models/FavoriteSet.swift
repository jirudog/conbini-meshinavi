import Foundation

/// お気に入り保存セット（端末内保存）
struct FavoriteSet: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var title: String
    var foodItemIds: [String]
    var memo: String = ""
    var scene: MealScene?
    var rating: Rating
    var createdAt: Date = Date()
}
