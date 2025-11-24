//
//  Club.swift
//  SportsNet
//
//  Created by Rikki on 10/10/2025.
//

struct Club: DropdownDisplayable, Codable {
    var id: String?
    var name: String
    let handle: String
    var profile_photo_url: String?
    let owner_id: String
    var managers_id: [String]?
    var players: [String]?
    var teams: [String]?
    var followers: [String]?
    var description: String?
    var played_sports: [String]?
    var sport_id_to_highlight_url: [String : String]?
    var displayName: String { name }
}
