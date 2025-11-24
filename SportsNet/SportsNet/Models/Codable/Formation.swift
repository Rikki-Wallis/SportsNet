import Foundation

struct Formation: Codable {
    var timestamp: Date
    var team_id: String?
    var rows: [FormationRow]
}

struct FormationRow: Codable {
    var name: String
    var playerSlots: Int
    var players: [String] // Player IDs
}
