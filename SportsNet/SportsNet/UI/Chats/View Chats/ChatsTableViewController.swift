//
//  ChatsTableViewController.swift
//  SportsNet
//
//  Created by Rikki on 22/10/2025.
//

import UIKit
import FirebaseAuth

class ChatsTableViewController: UITableViewController {

    //MARK: - Class Attributes

    var chats: [Chat] = []


    //MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Chats"
        tableView.register(ChatPreviewCell.self, forCellReuseIdentifier: ChatPreviewCell.identifier)
        loadChats()

        // Configure the navigation bar button to initiate a new chat
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(addChatTapped))
    }


    //MARK: - TableView Data Source

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return chats.count
    }


    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: ChatPreviewCell.identifier, for: indexPath) as? ChatPreviewCell else {
            return UITableViewCell()
        }

        let chat = chats[indexPath.row]
        cell.configure(with: chat)
        return cell
    }


    //MARK: - TableView Delegate

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let chat = chats[indexPath.row]
        let chatVC = ChatViewController(chat: chat)
        navigationController?.pushViewController(chatVC, animated: true)
    }


    //MARK: - Data Fetching

    /// Fetches the list of chat IDs associated with the current user and then retrieves the full `Chat` documents.
    private func loadChats() {
        self.chats.removeAll()

        guard let user = Auth.auth().currentUser else { return }

        // Fetch the array of chat IDs from the user's document
        FirestoreManager.shared.fetchField(for: Fetch.users, with: user.uid, fieldName: Fetch.chat_ids, as: [String].self) { chatData, error in
            if let chatData = chatData {
                // Retrieve each corresponding Chat document using the fetched IDs
                for chat_id in chatData {
                    FirestoreManager.shared.fetchDocument(from: Fetch.chats, with: chat_id, as: Chat.self) { result in
                        switch result {
                        case .success(let chat):
                            DispatchQueue.main.async {
                                self.chats.append(chat)
                                self.tableView.reloadData()
                            }
                        case.failure(let error):
                            print("Failed to fetch chat: \(error)")
                        }
                    }
                }
            } else {
                print("Could not load chat_ids: \(String(describing: error))")
            }
        }
    }


    //MARK: - Chat Management

    /// Creates a new chat document in Firestore involving the current user and the selected participants.
    ///
    /// If a duplicate chat already exists between the users, the existing chat is opened instead.
    ///
    /// - Parameter users: An array of `User` objects who will participate in the new chat.
    private func createChat(with users: [User]) {
        guard let currentUser = Auth.auth().currentUser else { return }
        var participants = users
        var loggedInUser: User?

        let group = DispatchGroup()

        // Fetch the current user's full profile to include in participants
        group.enter()
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: currentUser.uid, as: User.self) { result in
            switch result {
            case .success(let user):
                loggedInUser = user
                participants.append(user)
            case .failure(let error):
                print("Failed to fetch current user: \(error)")
            }
            group.leave()
        }

        // After fetching the current user, check for existing chats
        group.notify(queue: .main) {
            guard let loggedInUser = loggedInUser else { return }

            self.chatAlreadyExists(with: participants) { exists, existingChat in
                if exists, let chat = existingChat {
                    // Chat already exists: navigate to it
                    DispatchQueue.main.async {
                        print("Duplicate chat found, opening existing chat.")
                        let chatVC = ChatViewController(chat: chat)
                        self.navigationController?.pushViewController(chatVC, animated: true)
                    }
                    return
                }

                // If no duplicate is found, proceed with new chat creation
                var name: String = ""
                var photoUrl: String?

                // Determine chat name and photo URL based on participant count
                if participants.count > 2 {
                    name = "Unnamed Group Chat"
                } else {
                    for user in participants {
                        if user.handle != loggedInUser.handle {
                            name = user.displayName
                            photoUrl = user.profile_photo_url
                        }
                    }
                }

                // Initialize the new chat object
                var chat = Chat(id: nil, users: participants.map { $0.id ?? " " }, name: name, last_message: nil, message_ids: [], timestamp: Date(), photo_url: photoUrl)

                // Save the chat to Firestore
                FirestoreManager.shared.addDocument(to: Fetch.chats, data: chat) { result in
                    switch result {
                    case .success(let chatID):
                        chat.id = chatID

                        // Update the chat document with its own ID
                        FirestoreManager.shared.updateFields(in: Fetch.chats, documentID: chatID, fields: [Fetch.id : chatID])

                        // Update the chat_ids array for all participants
                        let updateGroup = DispatchGroup()

                        for user in participants {
                            if let userID = user.id {
                                updateGroup.enter()
                                FirestoreManager.shared.appendToArray(in: Fetch.users, documentID: userID, field: Fetch.chat_ids, value: chatID) { error in
                                    if let error = error {
                                        print("Error updating chat_ids for user \(userID): \(error)")
                                    }
                                    updateGroup.leave()
                                }
                            }
                        }

                        // Reload table view after all user updates complete
                        updateGroup.notify(queue: .main) {
                            self.loadChats()
                            self.tableView.reloadData()
                        }

                    case .failure(let error):
                        print("Could not create chat: \(error)")
                    }
                }
            }
        }
    }


    /// Checks if a chat already exists between the provided set of users.
    ///
    /// It queries the first user's chat list and checks if any of those chats contain the exact set of participants.
    ///
    /// - Parameters:
    ///   - users: The array of `User` objects to check for an existing chat.
    ///   - completion: A closure executed upon completion, returning a boolean indicating existence and the optional `Chat` object.
    private func chatAlreadyExists(with users: [User], completion: @escaping (Bool, Chat?) -> Void) {
        // Collect and sort user IDs for unique comparison
        let userIDs = users.compactMap { $0.id }.sorted()

        guard let firstUserID = userIDs.first else {
            completion(false, nil)
            return
        }

        // Fetch the first user's list of chat IDs
        FirestoreManager.shared.fetchField(for: Fetch.users, with: firstUserID, fieldName: Fetch.chat_ids, as: [String].self) { chatIDs, error in
            guard let chatIDs = chatIDs else {
                completion(false, nil)
                return
            }

            let group = DispatchGroup()
            var foundChat: Chat?

            // Iterate through potential chat IDs and fetch the full chat document
            for chatID in chatIDs {
                group.enter()
                FirestoreManager.shared.fetchDocument(from: Fetch.chats, with: chatID, as: Chat.self) { result in
                    if case .success(let chat) = result {
                        // Compare the sorted participant IDs with the required user IDs
                        let participantIDs = chat.users.sorted()
                        if participantIDs == userIDs {
                            foundChat = chat
                        }
                    }
                    group.leave()
                }
            }

            // Notify once all chat checks are complete
            group.notify(queue: .main) {
                if let chat = foundChat {
                    completion(true, chat)
                } else {
                    completion(false, nil)
                }
            }
        }
    }


    //MARK: - Actions

    /// Presents the `FriendPickerViewController` to allow the user to select participants for a new chat.
    @objc private func addChatTapped() {
        let friendPicker = FriendPickerViewController()

        friendPicker.overrideFriends = nil

        // Set the completion handler to create the chat once users are selected
        friendPicker.onUsersPicked = { [weak self] selectedUsers in
            guard let self = self else { return }

            self.createChat(with: selectedUsers)
        }

        // Present the friend picker wrapped in a navigation controller
        let nav = UINavigationController(rootViewController: friendPicker)
        present(nav, animated: true)
    }
}
