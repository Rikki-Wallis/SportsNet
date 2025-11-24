//
//  Team.swift
//  SportsNet
//
//  Created by Rikki on 10/10/2025.
//

struct Team: DropdownDisplayable, Codable {
    var id: String?
    let club_id: String
    let name: String
    let managers_id: [String]
    var players_id: [String]?
    let sport: String?
    var formation: Formation?
    var displayName: String {name}
}
