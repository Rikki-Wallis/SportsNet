/*
A view controller that displays a list of friends or users
for selection. It supports initial selection based on passed-in data
and notifies a delegate upon completion.
*/

import UIKit
import Foundation
import FirebaseAuth

// MARK: - Delegate

protocol FriendPickerDelegate: AnyObject {
    func friendPicker(_ picker: FriendPickerViewController, didSelectFriends friends: [User])
}

// MARK: - FriendPickerViewController

class FriendPickerViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    // MARK: - Class Properties

    weak var delegate: FriendPickerDelegate?
    weak var removePlayersDelegate: RemovePlayersDelegate?
    public var friends: [User] = []

    public var selectedFriends: [User] = [] {
        didSet {
            // Update the selected IDs set whenever selectedFriends changes
            selectedFriendIDs = Set(selectedFriends.compactMap { $0.id })
        }
    }

    private var selectedFriendIDs: Set<String> = []
    
    /// Closure executed when the user confirms their selection, providing an alternative to the delegate.
    public var onUsersPicked: (([User]) -> Void)?
    
    /// Optional array of users to display instead of fetching the current user's friends list.
    var overrideFriends: [User]?

    private let tableView = UITableView()


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        // Configure view
        view.backgroundColor = .systemBackground
        title = "Select Friends"

        // Setup Table
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "FriendCell")
        view.addSubview(tableView)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        // Setup Done Button
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Done", style: .done, target: self, action: #selector(doneTapped))

        // Check if we have override friends first
        if let overrideFriends = overrideFriends {
            print("Using override friends: \(overrideFriends.count) users")
            self.friends = overrideFriends
            // Sync selectedFriends with the loaded friends based on IDs
            self.syncSelectedFriends()
            self.tableView.reloadData()
        } else {
            print("Fetching friends from Firestore")
            fetchFriends()
        }
    }


    // MARK: - Fetch Methods

    /// Fetches the current user's list of followed users (friends) from Firestore.
    private func fetchFriends() {
        // Ensure the user is logged in
        guard let user = Auth.auth().currentUser else {
            print("No authenticated user")
            return
        }

        // Fetch the array of friend IDs from the current user's document
        FirestoreManager.shared.fetchField(for: Fetch.users, with: user.uid, fieldName: Fetch.following, as: [String].self) { [weak self] friends, error in
            if let error = error {
                print("Error fetching friend IDs: \(error)")
                return
            }

            guard let friendIDs = friends, !friendIDs.isEmpty else {
                print("No friends found")
                DispatchQueue.main.async {
                    self?.tableView.reloadData()
                }
                return
            }

            // Fetch the user objects corresponding to the IDs
            FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: friendIDs, as: User.self) { result in
                switch result {
                case .success(let fetchedFriends):
                    print("Fetched \(fetchedFriends.count) friends")
                    DispatchQueue.main.async {
                        self?.friends = fetchedFriends
                        // Sync selectedFriends with the loaded friends based on IDs
                        self?.syncSelectedFriends()
                        self?.tableView.reloadData()
                    }
                case .failure(let error):
                    print("Error fetching friends: \(error)")
                }
            }
        }
    }


    // MARK: - Helper Methods

    /// Synchronizes the `selectedFriends` array with the `friends` array based on the IDs stored in `selectedFriendIDs`.
    private func syncSelectedFriends() {
        selectedFriends = friends.filter { friend in
            guard let id = friend.id else { return false }
            return selectedFriendIDs.contains(id)
        }
        print("Synced selected friends: \(selectedFriends.count) out of \(friends.count)")
    }


    /// Handles the completion of the friend selection process, calling the appropriate delegate or closure.
    @objc private func doneTapped() {
        print("Done tapped with \(selectedFriends.count) selected friends")

        // Check which delegate/closure is set and call the appropriate one
        if let onUsersPicked = onUsersPicked {
            print("Calling onUsersPicked closure")
            onUsersPicked(Array(selectedFriends))
        } else if let removePlayersDelegate = removePlayersDelegate {
            print("Calling removePlayersDelegate (removal mode)")
            removePlayersDelegate.friendPicker(self, didSelectPlayersToRemove: Array(selectedFriends))
        } else if let delegate = delegate {
            print("Calling delegate (addition mode)")
            delegate.friendPicker(self, didSelectFriends: Array(selectedFriends))
        } else {
            print("No delegate set!")
        }

        dismiss(animated: true)
    }


    /// Sets the list of users to be displayed and reloads the table view.
    ///
    /// - Parameter users: The array of `User` objects to display.
    func setFriends(with users: [User]) {
        friends = users
        syncSelectedFriends()
        tableView.reloadData()
    }


    /// Notifies the `removePlayersDelegate` of the selected players for removal.
    ///
    /// - Parameter players: The array of `User` objects selected for removal.
    func didSelectPlayersForRemoval(players: [User]) {
        removePlayersDelegate?.friendPicker(self, didSelectPlayersToRemove: players)
    }


    /// Notifies the `delegate` of the selected players for addition.
    ///
    /// - Parameter players: The array of `User` objects selected for addition.
    func didSelectPlayersForAddition(players: [User]) {
        delegate?.friendPicker(self, didSelectFriends: players)
    }


    // MARK: - TableView Data Source

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        print("TableView showing \(friends.count) rows")
        return friends.count
    }


    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let friend = friends[indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: "FriendCell", for: indexPath)
        cell.textLabel?.text = friend.username

        // Check selection by ID
        let isSelected = selectedFriendIDs.contains(friend.id ?? "")
        cell.accessoryType = isSelected ? .checkmark : .none

        return cell
    }


    // MARK: - TableView Delegate

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let friend = friends[indexPath.row]
        guard let friendID = friend.id else { return }

        // Toggle selection by ID
        if selectedFriendIDs.contains(friendID) {
            // Remove from selection
            selectedFriendIDs.remove(friendID)
            if let index = selectedFriends.firstIndex(where: { $0.id == friendID }) {
                selectedFriends.remove(at: index)
            }
            print("Removed \(friend.username) from selection")
        } else {
            // Add to selection
            selectedFriendIDs.insert(friendID)
            selectedFriends.append(friend)
            print("Added \(friend.username) to selection")
        }

        tableView.reloadRows(at: [indexPath], with: .automatic)
    }
}
