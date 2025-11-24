import UIKit
import FirebaseAuth

class CreateTeamViewController: UIViewController {

    // MARK: - UI Components

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    let nameLabel = UILabel()
    let nameTextField = UITextField()
    let sportPickerButton = UIButton(type: .system)
    let playersLabel = UILabel()
    let playersPicker = TeamRowView()
    let createButton = UIButton(type: .system)


    // MARK: - Properties

    var selectedSports: [Sport] = []
    var selectedPlayers: [User] = []
    var club: Club


    // MARK: - Lifecycle

    init(club: Club) {
        self.club = club
        super.init(nibName: nil, bundle: nil)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Create A Team"
        view.backgroundColor = .systemBackground
        setupScrollView()
        setupUI()
        setupLayout()
        setupActions()
    }


    // MARK: - Scroll View Setup

    /// Sets up the main scroll view and the content stack view to handle scrolling of form elements.
    private func setupScrollView() {
        view.addSubview(scrollView)
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        scrollView.addSubview(contentStack)
        contentStack.axis = .vertical
        contentStack.spacing = 16
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 16),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 16),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -16),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -32),
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -32)
        ])
    }


    // MARK: - UI Setup

    /// Configures the visual properties for all UI components.
    private func setupUI() {
        nameLabel.text = "Give your Team a Name"
        nameLabel.textColor = .label
        nameLabel.font = .systemFont(ofSize: 16, weight: .semibold)

        nameTextField.placeholder = "Display Name"
        nameTextField.borderStyle = .roundedRect

        sportPickerButton.setTitle("Select a sport", for: .normal)
        sportPickerButton.setTitleColor(.white, for: .normal)
        sportPickerButton.backgroundColor = .label
        sportPickerButton.heightAnchor.constraint(equalToConstant: 44).isActive = true
        sportPickerButton.layer.cornerRadius = 8

        playersLabel.text = "Add Friends to your Team"
        playersLabel.textColor = .label
        playersLabel.font = .systemFont(ofSize: 16, weight: .semibold)

        playersPicker.heightAnchor.constraint(equalToConstant: 100).isActive = true
        playersPicker.delegate = self

        createButton.setTitle("Create Team", for: .normal)
        createButton.setTitleColor(.white, for: .normal)
        createButton.backgroundColor = .label
        createButton.layer.cornerRadius = 10
        createButton.heightAnchor.constraint(equalToConstant: 50).isActive = true
    }


    /// Adds all configured UI components to the content stack view.
    private func setupLayout() {
        [
            nameLabel,
            nameTextField,
            sportPickerButton,
            playersLabel,
            playersPicker,
            createButton
        ].forEach { contentStack.addArrangedSubview($0) }
    }


    // MARK: - Actions

    /// Sets up target-action connections for interactive UI elements.
    private func setupActions() {
        sportPickerButton.addTarget(self, action: #selector(openSportsSelection), for: .touchUpInside)
        createButton.addTarget(self, action: #selector(clickConfirm), for: .touchUpInside)
    }


    /// Presents the view controller for selecting a sport and updates the button title upon selection.
    @objc private func openSportsSelection() {
        let vc = SportsSelectionViewController()
        vc.selectedSports = selectedSports
        // Closure to handle selected sport(s) upon view controller dismissal
        vc.onSelectionComplete = { [weak self] selected in
            self?.selectedSports = selected
            self?.sportPickerButton.setTitle(selected.first?.name ?? "Select a sport", for: .normal)
        }
        navigationController?.pushViewController(vc, animated: true)
    }


    // MARK: - Confirm Creation

    /// Validates the form input and initiates the team creation process.
    @objc private func clickConfirm() {
        guard let name = nameTextField.text, !name.isEmpty else {
            showAlert(title: "Missing Name", message: "Please enter a valid name.")
            return
        }

        guard selectedSports.count == 1 else {
            showAlert(title: "Incorrect Number of Sports Selected", message: "Please select exactly one sport.")
            return
        }

        guard Auth.auth().currentUser != nil else {
            showAlert(title: "Not Logged In", message: "Please log in to continue.")
            return
        }

        // Proceed to create the team document
        createTeamDocument(
            clubID: club.id ?? " ",
            name: name,
            playersID: selectedPlayers.compactMap { $0.id },
            sport: selectedSports.first?.id ?? ""
        )
    }


    /// Creates a new Team document in Firestore, links it to the Club, and sends invites to selected players.
    ///
    /// - Parameters:
    ///   - clubID: The ID of the parent club.
    ///   - name: The name of the new team.
    ///   - playersID: An array of user IDs to receive invitations.
    ///   - sport: The ID of the selected sport.
    private func createTeamDocument(clubID: String, name: String, playersID: [String], sport: String) {
        // Initialize the new team object with empty player and manager lists
        var newTeam = Team(
            club_id: clubID,
            name: name,
            managers_id: [],
            players_id: [],
            sport: sport
        )

        // Add the new team document to Firestore
        FirestoreManager.shared.addDocument(to: Fetch.teams, data: newTeam) { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .success(let teamID):
                newTeam.id = teamID

                // Update team document with its ID
                FirestoreManager.shared.updateFields(in: Fetch.teams, documentID: teamID, fields: [Fetch.id: teamID]) { result in
                    if let error = result {
                        print("Error updating team with id: \(error)")
                    }
                }

                // Add team ID to club's teams array
                FirestoreManager.shared.appendToArray(
                    in: Fetch.clubs,
                    documentID: clubID,
                    field: Fetch.teams,
                    value: teamID
                ) { error in
                    if let error = error {
                        print("Error adding team to club: \(error)")
                    } else {
                        print("Team successfully added to club")
                    }
                }

                // Send team invites to selected players
                if !playersID.isEmpty {
                    print("Sending team invites to \(playersID.count) player(s)")
                    self.sendTeamInvitesToUsers(teamID: teamID, userIDs: playersID)
                }

                // Navigate back after team creation
                DispatchQueue.main.async {
                    print("Team successfully created.")
                    self.clearData()
                    self.navigationController?.popViewController(animated: true)
                }

            case .failure(let error):
                print("Error creating team document: \(error)")
                DispatchQueue.main.async {
                    let alert = UIAlertController(
                        title: "Error",
                        message: "Failed to create team. Please try again.",
                        preferredStyle: .alert
                    )
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    self.present(alert, animated: true)
                }
            }
        }
    }


    /// Sends team invites to a list of user IDs, checking for existing invites first.
    ///
    /// - Parameters:
    ///   - teamID: The ID of the team sending the invite.
    ///   - userIDs: An array of user IDs to receive the invite.
    private func sendTeamInvitesToUsers(teamID: String, userIDs: [String]) {
        let group = DispatchGroup()

        for userID in userIDs {
            group.enter()

            // Fetch user to get their existing invites
            FirestoreManager.shared.fetchDocument(from: Fetch.users, with: userID, as: User.self) { result in
                switch result {
                case .success(let user):
                    // Check for duplicate invites
                    FirestoreManager.shared.fetchDocuments(from: "team_invites", withIDs: user.team_invites ?? [], as: TeamInvite.self) { result in
                        switch result {
                        case .success(let invites):
                            // Check if invite already exists for this team
                            if let existingInviteIndex = invites.firstIndex(where: { $0.team_id == teamID }) {
                                var duplicateInvite = invites[existingInviteIndex]

                                if duplicateInvite.status != "pending" {
                                    // Resend invite by updating status to pending
                                    duplicateInvite.status = "pending"
                                    FirestoreManager.shared.setDocument(to: "team_invites", with: duplicateInvite.id ?? "", data: duplicateInvite) { error in
                                        if let error = error {
                                            print("Failed to update invite for user \(userID): \(error)")
                                        } else {
                                            print("Resent invite to user \(userID)")
                                        }
                                        group.leave()
                                    }
                                } else {
                                    print("Invite already pending for user \(userID)")
                                    group.leave()
                                }
                                return
                            }

                            // No duplicate - create new invite
                            var newInvite = TeamInvite(team_id: teamID, target_user: userID, status: "pending")

                            FirestoreManager.shared.addDocument(to: "team_invites", data: newInvite) { result in
                                switch result {
                                case .success(let inviteID):
                                    newInvite.id = inviteID

                                    // Update invite with its ID
                                    FirestoreManager.shared.setDocument(to: "team_invites", with: inviteID, data: newInvite) { error in
                                        if let error = error {
                                            print("Failed to update invite ID: \(error)")
                                            group.leave()
                                        } else {
                                            // Add invite ID to user's team_invites array
                                            FirestoreManager.shared.appendToArray(
                                                in: Fetch.users,
                                                documentID: userID,
                                                field: "team_invites",
                                                value: inviteID
                                            ) { error in
                                                if let error = error {
                                                    print("Failed to add invite to user \(userID): \(error)")
                                                } else {
                                                    print("Sent invite to user \(userID)")
                                                }
                                                group.leave()
                                            }
                                        }
                                    }

                                case .failure(let error):
                                    print("Failed to create invite for user \(userID): \(error)")
                                    group.leave()
                                }
                            }

                        case .failure(let error):
                            print("Failed to fetch invites for user \(userID): \(error)")
                            group.leave()
                        }
                    }

                case .failure(let error):
                    print("Failed to fetch user \(userID): \(error)")
                    group.leave()
                }
            }
        }

        group.notify(queue: .main) {
            print("All team invites sent for new team")
        }
    }


    // MARK: - Helpers

    /// Presents a standard UIAlertController to display an error or informational message.
    ///
    /// - Parameters:
    ///   - title: The title of the alert.
    ///   - message: The message content of the alert.
    private func showAlert(title: String, message: String) {
        DispatchQueue.main.async {
            let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            self.present(alert, animated: true)
        }
    }


    /// Clears the form fields and resets the selected data arrays.
    private func clearData() {
        nameTextField.text = ""
        playersPicker.updatePlayers([])
        selectedSports.removeAll()
    }
}


// MARK: - TeamRowViewDelegate

extension CreateTeamViewController: TeamRowViewDelegate {

    /// Handles the tap on the add user button, presenting the friend picker view controller.
    ///
    /// - Parameter availableFriends: An optional list of friends available to be picked.
    func didTapAddUser(availableFriends: [User]?) {
        let friendPicker = FriendPickerViewController()
        friendPicker.delegate = self
        friendPicker.selectedFriends = selectedPlayers
        navigationController?.pushViewController(friendPicker, animated: true)
    }


    /// Logs the selection of a user within the `TeamRowView`.
    ///
    /// - Parameter user: The `User` object that was selected.
    func didSelectUser(_ user: User) {
        print("Selected user: \(user.username ?? "Unknown")")
    }
}


// MARK: - FriendPickerDelegate

extension CreateTeamViewController: FriendPickerDelegate {

    /// Updates the list of selected players and the `playersPicker` UI after friends have been chosen.
    ///
    /// - Parameters:
    ///   - picker: The `FriendPickerViewController` that returned the selection.
    ///   - friends: The array of selected `User` objects.
    func friendPicker(_ picker: FriendPickerViewController, didSelectFriends friends: [User]) {
        selectedPlayers = friends
        playersPicker.updatePlayers(friends)
    }
}


// MARK: - Add Players (Send Invites)

extension TeamProfileTableViewController {

    /// Sends team invites to a list of selected users, checking for existing invites first.
    ///
    /// - Parameter selectedUsers: An array of `User` objects to send invitations to.
    private func sendTeamInvites(to selectedUsers: [User]) {
        guard let teamID = self.teamID else {
            print("No teamID available")
            return
        }

        let group = DispatchGroup()

        for user in selectedUsers {
            guard let userID = user.id else { continue }

            group.enter()

            // Fetch existing invites for this user
            FirestoreManager.shared.fetchDocuments(from: "team_invites", withIDs: user.team_invites ?? [], as: TeamInvite.self) { result in
                switch result {
                case .success(let invites):
                    // Check for duplicates
                    if let existingInviteIndex = invites.firstIndex(where: { $0.team_id == teamID }) {
                        var duplicateInvite = invites[existingInviteIndex]

                        if duplicateInvite.status != "pending" {
                            // Resend invite by updating status to pending
                            duplicateInvite.status = "pending"
                            FirestoreManager.shared.setDocument(to: "team_invites", with: duplicateInvite.id ?? "", data: duplicateInvite) { error in
                                if let error = error {
                                    print("Failed to update invite for \(user.username): \(error)")
                                } else {
                                    print("Resent invite to \(user.username)")
                                }
                                group.leave()
                            }
                        } else {
                            print("Invite already pending for \(user.username)")
                            group.leave()
                        }
                        return
                    }

                    // No duplicates — create new invite
                    var newInvite = TeamInvite(team_id: teamID, target_user: userID, status: "pending")

                    FirestoreManager.shared.addDocument(to: "team_invites", data: newInvite) { result in
                        switch result {
                        case .success(let inviteID):
                            newInvite.id = inviteID

                            // Update invite with its ID
                            FirestoreManager.shared.setDocument(to: "team_invites", with: inviteID, data: newInvite) { error in
                                if let error = error {
                                    print("Failed to update invite ID: \(error)")
                                } else {
                                    // Add invite ID to user's team_invites array
                                    FirestoreManager.shared.appendToArray(
                                        in: Fetch.users,
                                        documentID: userID,
                                        field: "team_invites",
                                        value: inviteID
                                    ) { error in
                                        if let error = error {
                                            print("Failed to add invite to user: \(error)")
                                        } else {
                                            print("Sent invite to \(user.username)")
                                        }
                                        group.leave()
                                    }
                                }
                            }

                        case .failure(let error):
                            print("Failed to create invite for \(user.username): \(error)")
                            group.leave()
                        }
                    }

                case .failure(let error):
                    print("Failed to fetch invites for \(user.username): \(error)")
                    group.leave()
                }
            }
        }

        group.notify(queue: .main) {
            print("All team invites sent")

            // Show confirmation alert
            let alert = UIAlertController(
                title: "Invites Sent",
                message: "Team invites have been sent to \(selectedUsers.count) player(s).",
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            self.present(alert, animated: true)
        }
    }
}
