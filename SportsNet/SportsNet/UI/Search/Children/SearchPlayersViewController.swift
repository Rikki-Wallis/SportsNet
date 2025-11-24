import UIKit
import FirebaseFirestore

class SearchPlayersViewController: UIViewController, UISearchBarDelegate, UITableViewDelegate, UITableViewDataSource {

    // MARK: - UI Components

    private let searchController = UISearchController(searchResultsController: nil)
    private let tableView = UITableView()


    // MARK: - Data

    private var allPlayers: [User] = []
    private var selectedUsers: [String: User] = [:]
    
    /// Closure called when players are confirmed (via the Send button).
    var onPlayerSelected: (([User]) -> Void)?
    
    /// Players already belonging to the team, used to filter search results.
    var teamPlayers: [User] = []
    
    /// The ID of the team the users are being invited to.
    var teamID: String?
    
    var sendButton: UIBarButtonItem?

    /// Closure called immediately when the selection changes (add/remove).
    var onSelectionChanged: (([User]) -> Void)?


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        configureSearchBar()
        configureSendButton()
        configureTableView()
    }


    // MARK: - Setup UI

    /// Configures the search bar and adds it to the navigation item.
    private func configureSearchBar() {
        searchController.searchBar.placeholder = "Invite Players to Join your Team"
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.searchBar.delegate = self
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false
    }


    /// Configures and sets up the table view for displaying search results.
    private func configureTableView() {
        view.addSubview(tableView)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(UserPreviewCell.self, forCellReuseIdentifier: UserPreviewCell.identifier)

        // Set constraints for the table view
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }


    /// Configures the 'Send' button and sets it as the navigation item's right bar button.
    private func configureSendButton() {
        let sendButton = UIBarButtonItem(title: "Send", style: .done, target: self, action: #selector(sendButtonTapped))
        navigationItem.rightBarButtonItem = sendButton
        // Initially disabled until a user is selected
        sendButton.isEnabled = false
        self.sendButton = sendButton
    }


    // MARK: - Actions

    /// Handles the Send button tap, triggering the process to send join requests to selected users.
    @objc private func sendButtonTapped() {
        // Ensure there are selected players
        let selectedUsersArray = allPlayers.filter { user in
            selectedUsers.keys.contains(user.id ?? "")
        }

        // If there are selected players, send the requests (or join the team)
        if !selectedUsersArray.isEmpty {
            sendJoinRequests(for: selectedUsersArray)
        }
    }


    // MARK: - Data Handling

    /// Initiates the process of sending a team join invitation to each selected user.
    ///
    /// - Parameter selectedUsers: An array of `User` objects to invite.
    private func sendJoinRequests(for selectedUsers: [User]) {
        guard let teamID = self.teamID else { return }

        let group = DispatchGroup()

        for user in selectedUsers {
            guard let userID = user.id else { continue }

            group.enter()

            // Fetch existing invites for this user
            FirestoreManager.shared.fetchDocuments(from: "team_invites", withIDs: user.team_invites ?? [], as: TeamInvite.self) { result in
                switch result {
                case .success(let invites):
                    // Check for duplicates
                    if invites.contains(where: { $0.team_id == teamID }) {

                        var duplicateInvite = invites[invites.firstIndex(where: {$0.team_id == teamID}) ?? 0]

                        // If the invite exists but is not pending, reset it to pending
                        if duplicateInvite.status != "pending" {
                            duplicateInvite.status = "pending"
                            FirestoreManager.shared.setDocument(to: "team_invites", with: duplicateInvite.id ?? " ", data: duplicateInvite)
                            return
                        } else {
                            print("Invite already sent to \(user.username)")
                            return
                        }
                    }

                    // No duplicates — create new invite
                    var newInvite = TeamInvite(team_id: teamID, target_user: userID, status: "pending")

                    // Add the new invite document to Firestore
                    FirestoreManager.shared.addDocument(to: "team_invites", data: newInvite) { result in
                        switch result {
                        case .success(let inviteID):
                            // Update the invite document with its ID
                            newInvite.id = inviteID
                            FirestoreManager.shared.setDocument(to: "team_invites", with: inviteID, data: newInvite)
                            // Add the invite ID to the user's list of team invites
                            FirestoreManager.shared.appendToArray(in: Fetch.users, documentID: userID, field: "team_invites", value: inviteID)
                            print("Sent invite to \(user.username )")
                        case .failure(let error):
                            print("Failed to create invite for \(user.username): \(error)")
                        }
                    }

                case .failure(let error):
                    print("Failed to fetch invites for \(user.username): \(error)")
                }
                group.leave()
            }
        }

        // Wait for all invites to process then dismiss
        group.notify(queue: .main) {
            print("All join requests processed. Dismissing view.")
            self.smartDismiss(animated: true)
        }
    }


    /// Dismisses the view controller, whether it was presented modally or pushed onto a navigation stack.
    ///
    /// - Parameters:
    ///   - animated: If `true`, the dismissal is animated.
    ///   - completion: An optional closure to execute after dismissal is complete.
    func smartDismiss(animated: Bool = true, completion: (() -> Void)? = nil) {
        if let navigationController = navigationController,
            navigationController.viewControllers.first != self {
            // If this VC was pushed, pop it
            navigationController.popViewController(animated: animated)
            completion?()
        } else if presentingViewController != nil {
            // If this VC was presented modally, dismiss it
            dismiss(animated: animated, completion: completion)
        } else {
            // Not presented or pushed — just call completion
            completion?()
        }
    }


    // MARK: - UISearchBarDelegate

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        guard !searchText.isEmpty else {
            // Clear results if search text is empty
            allPlayers.removeAll()
            tableView.reloadData()
            return
        }

        // Search Firestore for users whose handle contains the search text
        FirestoreManager.shared.fetchDocumentsWhereFieldContains(
            from: Fetch.users,
            field: Fetch.handle,
            queryString: searchText,
            as: User.self
        ) { [weak self] result in
            switch result {
            case .success(var users):
                let teamIDs = self?.teamPlayers.compactMap { $0.id }

                // Remove users who are already on the team from the search results
                users.removeAll { user in
                    teamIDs?.contains(user.id ?? " ") == true
                }

                // Insert any currently selected users who might have been filtered out by the search term
                if let selectedUsers = self?.selectedUsers.values {
                    for user in selectedUsers {
                        if !users.contains(where: { $0.id == user.id }) {
                            users.insert(user, at: 0)
                        }
                    }
                }

                self?.allPlayers = users
                DispatchQueue.main.async {
                    self?.tableView.reloadData()
                }
            case .failure(let error):
                print("Error fetching players: \(error)")
            }
        }
    }


    // MARK: - UITableViewDataSource

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return allPlayers.count
    }


    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: UserPreviewCell.identifier, for: indexPath) as? UserPreviewCell else {
            return UITableViewCell()
        }

        let user = allPlayers[indexPath.row]
        cell.configure(with: user)

        // Show tick if selected
        if selectedUsers[user.id ?? ""] != nil {
            cell.accessoryType = .checkmark
        } else {
            cell.accessoryType = .none
        }

        return cell
    }


    // MARK: - UITableViewDelegate

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let user = allPlayers[indexPath.row]
        let userId = user.id ?? ""

        // Toggle selection status
        if selectedUsers[userId] != nil {
            selectedUsers.removeValue(forKey: userId)
        } else {
            selectedUsers[userId] = user
        }

        // Update send button state based on selection count
        sendButton?.isEnabled = !selectedUsers.isEmpty

        // Reload the cell to update the checkmark accessory
        tableView.reloadRows(at: [indexPath], with: .automatic)
        
        // Notify handler of selection change
        onPlayerSelected?(Array(selectedUsers.values))
    }
}
