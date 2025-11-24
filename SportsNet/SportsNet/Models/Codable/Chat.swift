//
//  Chat.swift
//  SportsNet
//
//  Created by Rikki on 22/10/2025.
//

import Foundation

struct Chat : Codable {
    var id: String?
    let users: [String]
    let name: String
    let last_message: String?
    let message_ids: [String]?
    let timestamp: Date
    let photo_url: String?
}
