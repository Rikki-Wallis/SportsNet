//
//  User.swift
//  SportsNet
//
//  Created by Rikki on 9/10/2025.
//
public struct User: Codable, Equatable, DropdownDisplayable {
    // Required
    public var email: String
    public let password: String
    public let handle: String
    public var username: String
    public let id: String?
    
    // Profile
    public var profile_photo_url: String?
    public var played_sports: [String]? // Sport ids
    public var description: String?
    public var displayName: String { username }
    public var sport_id_to_highlight_url: [String : String]?
    
    // Social
    public var followers: [String]? // user ids
    public var following: [String]? // user ids
    public var club_following: [String]? // club ids
    
    // Chats
    public var chat_ids: [String]?
    
    // Posts and Feed
    public var posts: [String]? // post ids
    public var feed: [String]? // post ids
    public var listing_notifications: [String]?
    public var team_invites: [String]?
    
    // Clubs and Teams
    public var owned_clubs: [String]?
    public var managed_clubs: [String]?
    public var managed_teams: [String]?
    public var membered_clubs: [String]?
    public var membered_teams: [String]?
    
    // MARK: - Equatable
    public static func == (lhs: User, rhs: User) -> Bool {
        return lhs.id == rhs.id
    }
}


public enum UserType: String, CaseIterable, DropdownDisplayable {
    case athlete
    case club

    public var displayName: String {
        switch self {
        case .athlete:
            return "Athlete"
        case .club:
            return "Club"
        }
    }
}

