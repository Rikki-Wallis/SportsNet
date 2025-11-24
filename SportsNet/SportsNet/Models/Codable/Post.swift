
/*
struct to store the general data
of a post
*/
import Foundation

public struct Post: Codable {
    var id: String?
    
    // Required
    let user_id: String
    let sport_id: String
    let created_at: Date
    var likes_count: Int
    var comments_count: Int
    
    // Optionals
    var post_type: String?
    var players: [String]?
    var winner: String?
    var title: String?
    var caption: String?
    var club: String?
    var team: String?
    var date: Date?
    var location: Location?
    var score: String?
    var user_type: String?
    var schedule_type: String?
    var accepted: [String]?
    var declined: [String]?
    var like_ids: [String]?
    var comment_ids: [String]?
    var game_id: String?
}
