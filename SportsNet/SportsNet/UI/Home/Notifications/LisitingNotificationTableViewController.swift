//
//  LisitingNotificationTableViewController.swift
//  SportsNet
//
//  Created by Rikki on 8/11/2025.
//

import UIKit
import FirebaseAuth

final class ListingNotificationsTableViewController: UITableViewController {

    // MARK: - Properties

    private var listingNotifications: [ListingNotification] = []
    private var users: [User] = []
    private var notificationsToUsers: [String: User] = [:]
    private var notificationsToListings: [String: Post] = [:]


    // MARK: - Initialization

    init() {
        super.init(style: .plain)
        print("Initialized ListingNotificationsTableViewController.")
    }


    required init?(coder: NSCoder) {
        super.init(coder: coder)
        print("Loaded ListingNotificationsTableViewController from storyboard.")
    }


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        // Configure table view appearance
        title = "Listing Notifications"
        tableView.backgroundColor = .systemBackground
        tableView.register(ListingNotificationCell.self, forCellReuseIdentifier: ListingNotificationCell.identifier)
        tableView.rowHeight = 80
        tableView.separatorInset = .zero

        // Start data fetching process
        fetchListingNotifications()
    }


    // MARK: - Data Fetching

    /// Fetches the current user's listing notifications from the database.
    private func fetchListingNotifications() {
        guard let currentUser = Auth.auth().currentUser else {
            print("User is not logged in.")
            return
        }

        // Fetch the current user to get their notification IDs
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: currentUser.uid, as: User.self) { result in
            switch result {
            case .success(let user):
                // Fetch the actual notification documents
                FirestoreManager.shared.fetchDocuments(from: "notifications", withIDs: user.listing_notifications ?? [], as: ListingNotification.self) { result in
                    switch result {
                    case .success(let notifications):
                        print("Retrieved \(notifications.count) listing notifications.")
                        self.listingNotifications = notifications
                        self.fetchUsersAndListings()
                    case .failure(let error):
                        print("Error fetching notifications: \(error.localizedDescription)")
                    }
                }
            case .failure(let error):
                print("Failed fetching user: \(error)")
            }
        }
    }


    /// Fetches the user and listing data associated with the retrieved notifications.
    private func fetchUsersAndListings() {
        let postIDs = listingNotifications.map { $0.post_id }
        let userIDs = listingNotifications.map { $0.user_id }

        print("Fetching posts and users linked to notifications.")

        // Fetch all related posts
        FirestoreManager.shared.fetchDocuments(from: Fetch.posts, withIDs: postIDs, as: Post.self) { result in
            switch result {
            case .success(let posts):
                print("Retrieved \(posts.count) posts.")
                // Fetch all related users
                FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: userIDs, as: User.self) { result in
                    switch result {
                    case .success(let users):
                        print("Retrieved \(users.count) users.")
                        self.users = users

                        // Create lookup dictionaries for fast access
                        let postsByID = Dictionary(uniqueKeysWithValues: posts.compactMap { post in
                            post.id.map { ($0, post) }
                        })
                        let usersByID = Dictionary(uniqueKeysWithValues: users.compactMap { user in
                            user.id.map { ($0, user) }
                        })

                        // Map notifications to their associated models
                        var notifToUser: [String: User] = [:]
                        var notifToListing: [String: Post] = [:]

                        for notif in self.listingNotifications {
                            guard let notifID = notif.id else {
                                print("Skipping notification with nil id")
                                continue
                            }

                            if let user = usersByID[notif.user_id] {
                                notifToUser[notifID] = user
                            } else {
                                print("No user found for notification \(notifID) → user_id: \(notif.user_id)")
                            }

                            if let post = postsByID[notif.post_id] {
                                notifToListing[notifID] = post
                            } else {
                                print("No post found for notification \(notifID) → post_id: \(notif.post_id)")
                            }
                        }

                        self.notificationsToUsers = notifToUser
                        self.notificationsToListings = notifToListing

                        // Reload the table view on the main thread
                        DispatchQueue.main.async {
                            print("Reloading tableView with \(self.listingNotifications.count) notifications.")
                            self.tableView.reloadData()
                        }
                    case .failure(let error):
                        print("Could not fetch users: \(error.localizedDescription)")
                    }
                }
            case .failure(let error):
                print("Could not fetch posts: \(error.localizedDescription)")
            }
        }
    }


    // MARK: - TableView Data Source

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return listingNotifications.count
    }


    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: ListingNotificationCell.identifier, for: indexPath) as? ListingNotificationCell
        else {
            print("Could not dequeue NotificationCell.")
            return UITableViewCell()
        }

        let notification = listingNotifications[indexPath.row]
        guard let user = notificationsToUsers[notification.id ?? ""],
              let listing = notificationsToListings[notification.id ?? ""] else {
            return UITableViewCell()
        }

        // Configure cell with notification details
        cell.configureWithListingNotification(notification, user: user, listing: listing)

        return cell
    }


    // MARK: - TableView Delegate

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        let notification = listingNotifications[indexPath.row]
        guard let otherUser = notificationsToUsers[notification.id ?? ""] else {
            print("Cannot find user for notification")
            return
        }

        // Navigate to chat with the user who triggered the notification
        createOrOpenChat(with: otherUser)
    }


    // MARK: - Chat Creation/Navigation

    /// Navigates to an existing chat or creates a new one with the specified user.
    ///
    /// - Parameter otherUser: The `User` object to chat with.
    private func createOrOpenChat(with otherUser: User) {
        guard let currentUser = Auth.auth().currentUser else { return }

        // Fetch current user details for chat creation
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: currentUser.uid, as: User.self) { result in
            switch result {
            case .success(let user):
                let participants = [user, otherUser]
                // Check if chat already exists between these two users
                self.chatAlreadyExists(with: participants) { [weak self] exists, existingChat in
                    guard let self = self else { return }

                    if exists, let chat = existingChat {
                        // Chat exists, open it
                        print("Opening existing chat with \(otherUser.username)")
                        DispatchQueue.main.async {
                            let chatVC = ChatViewController(chat: chat)
                            self.navigationController?.pushViewController(chatVC, animated: true)
                        }
                    } else {
                        // Create new chat
                        print("Creating new chat with \(otherUser.username)")
                        self.createChat(with: participants, currentUser: user)
                    }
                }
            case .failure(let error):
                print("Error fetching current user: \(error)")
            }
        }
    }


    // MARK: - Helper Methods for Chat

    /// Checks if a chat already exists between the given set of users.
    ///
    /// - Parameters:
    ///   - users: An array of `User` objects who would be participants.
    ///   - completion: A closure returning a boolean indicating existence and the optional `Chat` object.
    private func chatAlreadyExists(with users: [User], completion: @escaping (Bool, Chat?) -> Void) {
        let userIDs = users.compactMap { $0.id }.sorted()

        guard let firstUserID = userIDs.first else {
            completion(false, nil)
            return
        }

        // Fetch chat IDs from the first user's profile
        FirestoreManager.shared.fetchField(for: Fetch.users, with: firstUserID, fieldName: Fetch.chat_ids, as: [String].self) { chatIDs, error in
            guard let chatIDs = chatIDs else {
                completion(false, nil)
                return
            }

            let group = DispatchGroup()
            var foundChat: Chat?

            // Check each chat to see if participants match
            for chatID in chatIDs {
                group.enter()
                FirestoreManager.shared.fetchDocument(from: Fetch.chats, with: chatID, as: Chat.self) { result in
                    if case .success(var chat) = result {
                        // Set the chat ID for the fetched object
                        chat.id = chatID

                        let participantIDs = chat.users.sorted()
                        if participantIDs == userIDs {
                            foundChat = chat
                        }
                    }
                    group.leave()
                }
            }

            // Execute completion once all chat documents have been checked
            group.notify(queue: .main) {
                if let chat = foundChat {
                    completion(true, chat)
                } else {
                    completion(false, nil)
                }
            }
        }
    }


    /// Creates a new chat document in the database and navigates to the chat view.
    ///
    /// - Parameters:
    ///   - participants: The array of `User` objects to include in the chat.
    ///   - currentUser: The `User` object representing the current user.
    private func createChat(with participants: [User], currentUser: User) {
        // Determine chat name and photo URL (for 1-on-1, use the other user's info)
        var name: String = ""
        var photoUrl: String?

        for user in participants {
            if user.id != currentUser.id {
                name = user.displayName
                photoUrl = user.profile_photo_url
            }
        }

        if name.isEmpty {
            name = "Chat"
        }

        // Initialize the new chat object
        var chat = Chat(
            id: nil,
            users: participants.compactMap { $0.id },
            name: name,
            last_message: nil,
            message_ids: nil,
            timestamp: Date(),
            photo_url: photoUrl
        )

        // Save new chat to Firestore
        FirestoreManager.shared.addDocument(to: Fetch.chats, data: chat) { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .success(let chatID):
                chat.id = chatID
                print("Chat ID: \(chatID)")

                // Add the new chat ID to each participant's user document
                let updateGroup = DispatchGroup()

                for user in participants {
                    if let userID = user.id {
                        updateGroup.enter()
                        FirestoreManager.shared.appendToArray(
                            in: Fetch.users,
                            documentID: userID,
                            field: Fetch.chat_ids,
                            value: chatID
                        ) { error in
                            if let error = error {
                                print("Failed to update chat_ids for user \(userID): \(error)")
                            }
                            updateGroup.leave()
                        }
                    }
                }

                // Navigate to chat after all user profiles have been updated
                updateGroup.notify(queue: .main) {
                    let chatVC = ChatViewController(chat: chat)
                    self.navigationController?.pushViewController(chatVC, animated: true)
                }

            case .failure(let error):
                print("Could not create chat: \(error)")
                DispatchQueue.main.async {
                    let alert = UIAlertController(
                        title: "Error",
                        message: "Failed to create chat. Please try again.",
                        preferredStyle: .alert
                    )
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    self.present(alert, animated: true)
                }
            }
        }
    }
}
