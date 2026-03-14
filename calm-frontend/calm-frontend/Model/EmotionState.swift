import Foundation

enum InterventionType: String, Codable {
    case none
    case boxBreathing = "box_breathing"
    case grounding54321 = "grounding_5_4_3_2_1"
}

enum DistressLevel: String, Codable {
    case none
    case moderate
    case high
}

struct InterventionMessage: Codable {
    let type: String
    let level: DistressLevel
    let intervention: InterventionType
    let anxietyScore: Double

    enum CodingKeys: String, CodingKey {
        case type
        case level
        case intervention
        case anxietyScore = "anxiety_score"
    }
}
