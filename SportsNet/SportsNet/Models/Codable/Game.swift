//
//  Game.swift
//  SportsNet
//
//  Created by Rikki on 9/11/2025.
//

import Foundation

public struct Game : Codable {
    // ids
    var id : String?
    let team_id: String
    let club_id: String
    // game status
    var status: String
    var friendly_score: Int
    var opponent_score: Int
    // details
    var info: String?
    // players
    var attended: [String]
    var players: [String]
    var accepted: [String]
    var declined: [String]
    // details
    var location: Location?
    var date: Date?
}
