//
//  Message.swift
//  SportsNet
//
//  Created by Rikki on 22/10/2025.
//

import Foundation

struct Message: Identifiable, Codable {
    var id: String?
    var sender_id: String?
    var text: String
    var timestamp: Date
    var recieved: Bool
}
