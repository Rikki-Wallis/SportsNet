//
//  Comment.swift
//  SportsNet
//
//  Created by Rikki on 7/11/2025.
//

import Foundation

public struct Comment: Codable {
    let user_id: String
    let post_id: String
    var id: String?
    let text: String
    let timestamp: Date
}
