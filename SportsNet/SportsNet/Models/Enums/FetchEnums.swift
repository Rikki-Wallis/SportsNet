/*
Enums that are used when fetching data from firestore
*/

public enum Fetch {
    // Collections
    static let users = "users"
    static let teams = "teams"
    static let sports = "sports"
    static let clubs = "clubs"
    static let posts = "posts"
    static let chats = "chats"

    // General Fields
    static let name = "name"
    static let id = "id"
    static let email = "email"
    static let handle = "handle"
    static let password = "password"
    static let username = "username"

    // More Specific Fields
    static let owner_id = "owner_id"
    static let club_id = "club_id"
    static let club_name = "club_name"
    static let managers_id = "managers_id"
    static let players_id = "players_id"
    static let teams_managed = "teams_managed"
    
    static let owned_clubs = "owned_clubs"
    static let managed_clubs = "managed_clubs"
    static let managed_teams = "managed_teams"
    static let membered_clubs = "membered_clubs"
    static let membered_teams = "membered_teams"
    
    static let friends = "friends"
    static let profile_photo_url = "profile_photo_url"
    static let played_sports = "played_sports"
    static let post_type = "post_type"
    static let chat_ids = "chat_ids"
    static let account_type = "account_type"
    static let athlete = "athlete"
    static let club = "club"
    static let followers = "followers"
    static let following = "following"
    static let feed = "feed"
    static let club_following = "club_following"
}
