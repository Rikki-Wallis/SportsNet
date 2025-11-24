import UIKit
import FirebaseFirestore

protocol RemovePlayersDelegate: AnyObject {
    func friendPicker(_ picker: FriendPickerViewController, didSelectPlayersToRemove players: [User])
}


class TeamProfileTableViewController: UITableViewController, FormationLineCellDelegate, FriendPickerDelegate, FormationEditorDelegate {

    // MARK: - Properties

    private var formation: Formation?
    var teamID: String!
    private var team: Team?
    private var currentRowBeingEdited: FormationRow?
    private var profileMode: ClubProfileMode = .viewer

    private var hasLoadedFormationInitially = false


    // MARK: - Configuration

    /// Sets the profile interaction mode for the view controller.
    ///
    /// - Parameter mode: The `ClubProfileMode` to set.
    func setProfileMode(_ mode: ClubProfileMode) {
        self.profileMode = mode
    }


    // MARK: - FormationLineCellDelegate

    /// Handles the selection of players to move to the currently selected row.
    ///
    /// This removes the selected players from all existing rows in the formation
    /// and adds them to the target row, provided there is enough space.
    ///
    /// - Parameters:
    ///   - players: An array of `User` objects to be moved.
    ///   - fromRow: The `FormationRow` the players were selected from (unused in this implementation, players are taken from the whole team).
    func didSelectPlayersToMove(_ players: [User], fromRow: FormationRow) {
        guard profileMode != .viewer else { return }
        guard var formation = self.formation else { return }

        let playerIDs = players.map { $0.id ?? "" }

        guard let targetRowIndex = formation.rows.firstIndex(where: { $0.name == currentRowBeingEdited?.name }) else {
            print("Could not find target row")
            return
        }

        let targetRow = formation.rows[targetRowIndex]
        let maxSlots = targetRow.playerSlots
        let currentPlayersCount = targetRow.players.count

        // Check if adding the players exceeds the row's capacity
        if players.count + currentPlayersCount > maxSlots {
            showAlert(title: "Not Enough Space", message: "Cannot add \(players.count) players. Only \(maxSlots - currentPlayersCount) slots available.")
            return
        }

        // Remove players from all rows to prevent duplicates
        for i in 0..<formation.rows.count {
            formation.rows[i].players.removeAll { playerID in
                playerIDs.contains(playerID)
            }
        }

        // Add players to the target row
        formation.rows[targetRowIndex].players.append(contentsOf: playerIDs)

        print("Moved \(players.count) players to \(targetRow.name)")

        self.formation = formation
        saveFormationToFirestore()
        tableView.reloadData()
    }


    /// Presents a `FriendPickerViewController` to select players to add to the given formation row.
    ///
    /// - Parameter row: The `FormationRow` that the players will be added to.
    func addPlayerTapped(forRow row: FormationRow) {
        guard profileMode != .viewer else { return }

        print("Add player tapped for row: \(row.name)")

        currentRowBeingEdited = row

        guard let allTeamPlayerIDs = team?.players_id, !allTeamPlayerIDs.isEmpty else {
            print("No players in team")
            showAlert(title: "No Players", message: "This team has no players yet.")
            return
        }

        print("Fetching \(allTeamPlayerIDs.count) team players")

        // Fetch user objects for all players in the team
        FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: allTeamPlayerIDs, as: User.self) { [weak self] result in
            switch result {
            case .success(let users):
                print("Fetched \(users.count) users for friend picker")
                DispatchQueue.main.async {
                    guard let self = self else { return }

                    // Configure and present the friend picker
                    let friendPickerVC = FriendPickerViewController()
                    friendPickerVC.delegate = self
                    friendPickerVC.overrideFriends = users
                    friendPickerVC.title = "Add to \(row.name)"

                    let navController = UINavigationController(rootViewController: friendPickerVC)
                    self.present(navController, animated: true)
                }
            case .failure(let error):
                print("Error fetching users: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self?.showAlert(title: "Error", message: "Failed to load players: \(error.localizedDescription)")
                }
            }
        }
    }


    // MARK: - FormationEditorDelegate

    /// Updates the formation data after it has been edited in the `FormationEditorViewController`.
    ///
    /// - Parameters:
    ///   - formation: The updated `Formation` object.
    ///   - teamID: The ID of the team.
    func formationEditorDidUpdate(_ formation: Formation, teamID: String) {
        print("FormationEditorDelegate called, updating formation")
        self.formation = formation
        tableView.reloadData()
    }


    // MARK: - FriendPickerDelegate

    /// Handles the selected friends returned from the `FriendPickerViewController` for adding players to a row.
    ///
    /// - Parameters:
    ///   - picker: The `FriendPickerViewController` instance.
    ///   - friends: An array of `User` objects selected to be added.
    func friendPicker(_ picker: FriendPickerViewController, didSelectFriends friends: [User]) {
        print("Friend picker returned \(friends.count) selected friends")

        guard var formation = self.formation else {
            print("No formation available")
            return
        }

        guard let targetRow = currentRowBeingEdited else {
            print("No target row set")
            return
        }

        guard let rowIndex = formation.rows.firstIndex(where: { $0.name == targetRow.name }) else {
            print("Could not find target row: \(targetRow.name)")
            return
        }

        let maxSlots = formation.rows[rowIndex].playerSlots
        let currentPlayersCount = formation.rows[rowIndex].players.count

        // Check for capacity limit
        if friends.count + currentPlayersCount > maxSlots {
            showAlert(title: "Not Enough Space", message: "Cannot add \(friends.count) players. Only \(maxSlots - currentPlayersCount) slots available.")
            return
        }

        let friendIDs = friends.map { $0.id ?? "" }

        // Remove selected players from all other rows
        for i in 0..<formation.rows.count {
            formation.rows[i].players.removeAll { playerID in
                friendIDs.contains(playerID)
            }
        }

        // Add selected players to the target row
        formation.rows[rowIndex].players.append(contentsOf: friendIDs)

        print("Added \(friends.count) players to \(targetRow.name)")
        print("Row now has \(formation.rows[rowIndex].players.count) players")

        self.formation = formation
        saveFormationToFirestore()
        tableView.reloadData()

        currentRowBeingEdited = nil
    }


    // MARK: - Helper

    /// Displays an alert controller with the given title and message.
    ///
    /// - Parameters:
    ///   - title: The title of the alert.
    ///   - message: The message body of the alert.
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        tableView.register(FormationLineCell.self, forCellReuseIdentifier: FormationLineCell.reuseIdentifier)
        tableView.tableFooterView = UIView()

        // Set up navigation bar buttons if the user is not a viewer
        if profileMode != .viewer {
            // Right button: Edit formation rows/slots
            let editButton = UIBarButtonItem(
                image: UIImage(systemName: "gearshape"),
                style: .plain,
                target: self,
                action: #selector(editFormationTapped)
            )

            // Right button: Add players to the team
            let addButton = UIBarButtonItem(
                barButtonSystemItem: .add,
                target: self,
                action: #selector(addPlayersTapped)
            )

            // Right button: Remove players from the team
            let removeButton = UIBarButtonItem(
                image: UIImage(systemName: "minus.circle"),
                style: .plain,
                target: self,
                action: #selector(removePlayersTapped)
            )

            navigationItem.rightBarButtonItems = [editButton, addButton, removeButton]
        }
    }


    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
    }


    // MARK: - Public

    /// Loads the team data and triggers the initial fetch of the team's formation.
    ///
    /// - Parameter team: The `Team` object to load.
    func loadTeam(_ team: Team) {
        print("Loading team: \(team.name)")
        self.team = team
        self.teamID = team.id ?? ""

        // Only load the formation once upon initial team setting
        if !hasLoadedFormationInitially {
            loadLatestFormationFromFirestore()
            hasLoadedFormationInitially = true
        }
    }


    // MARK: - Actions

    /// Handles the action for adding new players to the team.
    @objc func addPlayersTapped() {
        let searchPlayersVC = SearchPlayersViewController()
        
        // Fetch current team players to pass to the search view controller
        FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: team?.players_id ?? [], as: User.self) { result in
            switch result {
            case .success(let users):
                searchPlayersVC.teamPlayers = users
                searchPlayersVC.teamID = self.teamID
                // Define action to perform when players are selected
                searchPlayersVC.onPlayerSelected = { players in
                    for player in players {
                        print("Tapped player: \(player.handle)")
                    }
                }
                self.navigationController?.pushViewController(searchPlayersVC, animated: true)
            case .failure(let error):
                print("Failed to fetch team players: \(error)")
            }
        }
    }


    /// Handles the action for removing players from the team and presents the `FriendPickerViewController` for selection.
    @objc func removePlayersTapped() {
        guard profileMode != .viewer else { return }

        guard let formation = self.formation else {
            print("No formation loaded")
            return
        }

        guard let teamPlayerIDs = team?.players_id, !teamPlayerIDs.isEmpty else {
            print("No players in team")
            showAlert(title: "No Players", message: "This team has no players to remove.")
            return
        }

        // Fetch user data for all team players
        FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: teamPlayerIDs, as: User.self) { [weak self] result in
            switch result {
            case .success(let users):
                print("Fetched \(users.count) team players for friend picker")

                DispatchQueue.main.async {
                    // Set up the friend picker view controller to allow player removal
                    let friendPickerVC = FriendPickerViewController()
                    friendPickerVC.removePlayersDelegate = self
                    friendPickerVC.overrideFriends = users
                    friendPickerVC.title = "Remove Players"

                    // Present the picker
                    let navController = UINavigationController(rootViewController: friendPickerVC)
                    self?.present(navController, animated: true)
                }

            case .failure(let error):
                print("Error fetching users: \(error.localizedDescription)")
                DispatchQueue.main.async {
                    self?.showAlert(title: "Error", message: "Failed to load players: \(error.localizedDescription)")
                }
            }
        }
    }


    // MARK: - Formations

    /// Fetches the latest formation document from the team's subcollection in Firestore.
    ///
    /// If no formation is found, it calls `createDefaultFormation(teamID:)`.
    private func loadLatestFormationFromFirestore() {
        guard let teamID = teamID else {
            print("teamID is nil, cannot fetch formation")
            return
        }

        print("Loading formation for team: \(teamID)")

        // Fetch all formation documents and select the one with the latest timestamp
        FirestoreManager.shared.fetchSubCollection(
            parentCollection: Fetch.teams,
            documentID: teamID,
            subCollection: "formation"
        ) { [weak self] (formations: [Formation]?, error) in
            if let error = error {
                print("Error fetching formations: \(error.localizedDescription)")
                return
            }

            guard let formations = formations, !formations.isEmpty else {
                print("No formations found, creating default")
                self?.createDefaultFormation(teamID: teamID)
                return
            }

            // Find the newest formation based on the timestamp
            let newestFormation = formations.sorted(by: { $0.timestamp > $1.timestamp }).first

            print("Loaded formation with \(newestFormation?.rows.count ?? 0) rows")

            if let formation = newestFormation {
                for row in formation.rows {
                    print("- \(row.name): \(row.players.count)/\(row.playerSlots) players")
                }
            }

            // Update UI on the main thread
            DispatchQueue.main.async {
                // Reset cells to ensure correct state after a fetch
                self?.tableView.visibleCells.forEach { cell in
                    if let formationCell = cell as? FormationLineCell {
                        formationCell.reset()
                    }
                }

                self?.formation = newestFormation
                self?.tableView.reloadData()
            }
        }
    }


    /// Creates a default formation with standard rows (Attack, Midfield, Defence, Bench)
    /// and places all existing team players into the "Bench" row.
    ///
    /// - Parameter teamID: The ID of the team.
    private func createDefaultFormation(teamID: String) {
        let players = team?.players_id ?? []

        print("Creating default formation with \(players.count) players")

        let defaultFormation = Formation(
            timestamp: Date(),
            team_id: teamID,
            rows: [
                FormationRow(name: "Attack", playerSlots: 3, players: []),
                FormationRow(name: "Midfield", playerSlots: 3, players: []),
                FormationRow(name: "Defence", playerSlots: 5, players: []),
                FormationRow(name: "Bench", playerSlots: 100, players: players) // All players start on the bench
            ]
        )

        self.formation = defaultFormation
        saveFormationToFirestore()
        tableView.reloadData()
    }


    // MARK: - Actions

    /// Pushes the `FormationEditorViewController` to allow the user to edit the formation rows and slots.
    @objc private func editFormationTapped() {
        guard let formation = formation else { return }

        let editorVC = FormationEditorViewController()
        editorVC.formation = formation
        editorVC.teamID = teamID
        editorVC.delegate = self
        
        navigationController?.pushViewController(editorVC, animated: true)
    }


    // MARK: - TableView DataSource

    override func numberOfSections(in tableView: UITableView) -> Int {
        return formation?.rows.count ?? 0
    }


    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return 1
    }


    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let row = formation?.rows[indexPath.section],
              let cell = tableView.dequeueReusableCell(withIdentifier: FormationLineCell.reuseIdentifier, for: indexPath) as? FormationLineCell else {
            return UITableViewCell()
        }

        cell.delegate = self
        cell.configure(with: row, mode: profileMode)
        return cell
    }


    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return formation?.rows[section].name
    }


    // MARK: - Save Formation

    /// Updates the formation's timestamp and saves the current formation to Firestore in the "current" document of the subcollection.
    private func saveFormationToFirestore() {
        guard var formation = self.formation else {
            print("No formation to save")
            return
        }

        formation.timestamp = Date()
        self.formation = formation

        print("Saving formation to Firestore...")
        for row in formation.rows {
            print("- Saving \(row.name): \(row.players.count) players")
        }

        // Save the updated formation
        FirestoreManager.shared.updateSubCollection(
            parentCollection: Fetch.teams,
            documentID: teamID ?? "",
            subCollection: "formation",
            documentIDInSub: "current",
            data: formation
        ) { error in
            if let error = error {
                print("Error saving formation: \(error.localizedDescription)")
            } else {
                print("Formation saved successfully")
            }
        }
    }
}


// MARK: - RemovePlayersDelegate

extension TeamProfileTableViewController: RemovePlayersDelegate {

    /// Handles the selected players to be removed from the team.
    ///
    /// This removes the players from the formation, from the team's player list,
    /// and updates the user and club records as necessary.
    ///
    /// - Parameters:
    ///   - picker: The `FriendPickerViewController` instance.
    ///   - players: An array of `User` objects selected for removal.
    func friendPicker(_ picker: FriendPickerViewController, didSelectPlayersToRemove players: [User]) {
        print("Friend picker returned \(players.count) selected players for removal")

        guard var formation = self.formation else {
            print("No formation available")
            return
        }

        let userIDs = players.compactMap { $0.id }

        // Remove selected players from all formation rows
        for i in 0..<formation.rows.count {
            let originalCount = formation.rows[i].players.count
            formation.rows[i].players.removeAll { playerID in
                userIDs.contains(playerID)
            }
            let removedCount = originalCount - formation.rows[i].players.count
            if removedCount > 0 {
                print("Removed \(removedCount) player(s) from row \(formation.rows[i].name)")
            }
        }

        // Update the local formation property BEFORE saving
        self.formation = formation

        print("Saving updated formation to Firestore...")

        // Update the formation in Firestore
        FirestoreManager.shared.updateSubCollection(
            parentCollection: Fetch.teams,
            documentID: teamID ?? "",
            subCollection: "formation",
            documentIDInSub: "current",
            data: formation
        ) { [weak self] error in
            if let error = error {
                print("Error saving updated formation: \(error.localizedDescription)")
            } else {
                print("Formation updated successfully in Firestore")

                // Reload table view on main thread after successful save
                DispatchQueue.main.async {
                    self?.tableView.reloadData()
                }
            }
        }

        // Remove players from team's `players_id` array
        guard var team = self.team else {
            print("No team available")
            return
        }

        for userID in userIDs {
            if let index = team.players_id?.firstIndex(of: userID) {
                team.players_id?.remove(at: index)
                print("Removed player \(userID) from team.players_id")
            }
        }

        // Save updated team
        FirestoreManager.shared.setDocument(to: Fetch.teams, with: teamID ?? "", data: team) { error in
            if let error = error {
                print("Error updating team: \(error.localizedDescription)")
            } else {
                print("Team updated successfully")
            }
        }

        // Update local team reference
        self.team = team

        // Handle removal of the players from their associated teams and clubs
        print("Updating user documents...")
        FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: userIDs, as: User.self) { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .success(let users):
                print("Fetched \(users.count) users to update")

                // Use DispatchGroup to handle async user updates
                let updateGroup = DispatchGroup()

                for user in users {
                    updateGroup.enter()

                    // Create mutable copy of user
                    var updatedUser = user

                    // Remove from membered_teams
                    if let index = updatedUser.membered_teams?.firstIndex(of: self.teamID ?? "") {
                        updatedUser.membered_teams?.remove(at: index)
                        print("Removing \(user.username) from membered_teams")
                    }

                    // Check if user should be removed from club
                    self.checkAndRemoveFromClub(user: updatedUser) { finalUser in
                        // Save updated user
                        FirestoreManager.shared.setDocument(to: Fetch.users, with: finalUser.id ?? "", data: finalUser) { error in
                            if let error = error {
                                print("Error updating user \(finalUser.username): \(error.localizedDescription)")
                            } else {
                                print("Updated user \(finalUser.username)")
                            }
                            updateGroup.leave()
                        }
                    }
                }

                updateGroup.notify(queue: .main) {
                    print("All user updates completed")
                }

            case .failure(let error):
                print("Error fetching users for removal: \(error.localizedDescription)")
            }
        }
    }


    /// Checks if a user should be removed from the club they are currently in, typically if they have no other teams in that club.
    ///
    /// - Parameters:
    ///   - user: The user object to update.
    ///   - completion: A closure that returns the final updated user object.
    private func checkAndRemoveFromClub(user: User, completion: @escaping (User) -> Void) {
        var updatedUser = user

        guard let clubID = self.team?.club_id, let userID = user.id else {
            completion(updatedUser)
            return
        }

        // Fetch all teams the user is part of
        let memberedTeamIDs = user.membered_teams ?? []

        // If the user is no longer a member of any team, remove them from the club directly
        guard !memberedTeamIDs.isEmpty else {
            if let index = updatedUser.membered_clubs?.firstIndex(of: clubID) {
                updatedUser.membered_clubs?.remove(at: index)
                print("Removed \(user.username) from user.membered_clubs (no teams remaining)")
            }

            // Remove from club.players
            self.removePlayerFromClub(clubID: clubID, playerID: userID)

            completion(updatedUser)
            return
        }

        // Check if user has any other teams in this club
        let group = DispatchGroup()
        var teamsInSameClub = 0

        for teamID in memberedTeamIDs {
            group.enter()
            FirestoreManager.shared.fetchDocument(from: Fetch.teams, with: teamID, as: Team.self) { result in
                if case .success(let team) = result, team.club_id == clubID {
                    teamsInSameClub += 1
                }
                group.leave()
            }
        }

        group.notify(queue: .main) {
            print("User \(user.username) has \(teamsInSameClub) team(s) in this club")

            // Only remove from club if they have no teams left in this club
            if teamsInSameClub == 0 {
                // Check if they're a manager or owner before removing them completely
                self.checkIfUserIsManagerOrOwner(userID: userID, clubID: clubID) { isManagerOrOwner in
                    if !isManagerOrOwner {
                        // Remove from user.membered_clubs
                        if let index = updatedUser.membered_clubs?.firstIndex(of: clubID) {
                            updatedUser.membered_clubs?.remove(at: index)
                            print("Removed \(user.username) from user.membered_clubs")
                        }

                        // Remove from club.players
                        self.removePlayerFromClub(clubID: clubID, playerID: userID)
                    } else {
                        print("User \(user.username) is manager/owner, keeping in club")
                    }

                    completion(updatedUser)
                }
            } else {
                print("User \(user.username) still has teams in club, keeping in club.players")
                completion(updatedUser)
            }
        }
    }


    /// Removes a player's ID from the `players` array in the corresponding club document.
    ///
    /// - Parameters:
    ///   - clubID: The ID of the club document.
    ///   - playerID: The ID of the player to remove.
    private func removePlayerFromClub(clubID: String, playerID: String) {
        FirestoreManager.shared.fetchDocument(from: Fetch.clubs, with: clubID, as: Club.self) { result in
            switch result {
            case .success(var club):
                if let index = club.players?.firstIndex(of: playerID) {
                    club.players?.remove(at: index)
                    print("Removing player \(playerID) from club.players")

                    // Save updated club
                    FirestoreManager.shared.setDocument(to: Fetch.clubs, with: clubID, data: club) { error in
                        if let error = error {
                            print("Error updating club.players: \(error.localizedDescription)")
                        } else {
                            print("Club.players updated successfully")
                        }
                    }
                } else {
                    print("Player \(playerID) not found in club.players")
                }
            case .failure(let error):
                print("Error fetching club: \(error.localizedDescription)")
            }
        }
    }


    /// Checks if a user holds a management or ownership role within a specific club.
    ///
    /// - Parameters:
    ///   - userID: The ID of the user to check.
    ///   - clubID: The ID of the club.
    ///   - completion: A closure that returns a `Bool` indicating if the user is a manager or owner.
    private func checkIfUserIsManagerOrOwner(userID: String, clubID: String, completion: @escaping (Bool) -> Void) {
        FirestoreManager.shared.fetchDocument(from: Fetch.clubs, with: clubID, as: Club.self) { result in
            switch result {
            case .success(let club):
                // Check if user is the owner
                let isOwner = club.owner_id == userID

                // Check if user is in managers_id array
                let isManager = club.managers_id?.contains(userID) ?? false

                let isManagerOrOwner = isOwner || isManager

                if isManagerOrOwner {
                    print("User \(userID) is \(isOwner ? "owner" : "manager") of club")
                } else {
                    print("User \(userID) is not manager or owner of club")
                }

                completion(isManagerOrOwner)

            case .failure(let error):
                print("Error fetching club to check manager/owner status: \(error.localizedDescription)")
                // On error, assume they're not a manager/owner (safer to remove)
                completion(false)
            }
        }
    }
}
