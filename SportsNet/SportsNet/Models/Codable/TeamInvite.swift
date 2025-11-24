//
//  TeamInvite.swift
//  SportsNet
//
//  Created by Rikki on 8/11/2025.
//

public struct TeamInvite: Codable {
    var id: String?
    let team_id: String
    var target_user: String
    var status: String
}
