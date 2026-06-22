import Foundation

/// 悪い習慣を現実的な代替に置き換える提案
struct ReplacementRule: Codable, Identifiable, Hashable {
    let id: String
    let badHabitTitle: String
    let badFoodIds: [String]
    let replacementFoodIds: [String]
    let explanation: String
}
