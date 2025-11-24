//
//  ManageClubTableViewController.swift
//  SportsNet
//
//  Created by Rikki on 5/10/2025.
//
import UIKit
import FirebaseAuth

class ManageClubTableViewController: UITableViewController {

    // MARK: - Properties

    private var ownedClubs: [Club] = []
    private var managedClubs: [Club] = []
    private var memberedClubs: [Club] = []

    private let sections = ["Owned Clubs", "Managed Clubs", "Membered Clubs"]

    /// Flag to track if the view controller is displaying another user's clubs rather than the logged-in user's.
    public var isViewingOtherUser: Bool = false


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupNavigationBar()
        setupTableView()
        if isViewingOtherUser {
            let _: String? // Placeholder for actual userID
        } else {
            fetchUserAndClubs()
        }
    }


    // MARK: - UI Setup

    /// Configures the navigation bar, hiding the "Add" button if viewing another user's profile.
    private func setupNavigationBar() {
        if !isViewingOtherUser {
            let addButton = UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(addClubTapped))
            navigationItem.rightBarButtonItem = addButton
        } else {
            navigationItem.rightBarButtonItem = nil
        }
    }


    /// Configures the table view cell registration and sets up the refresh control.
    private func setupTableView() {
        tableView.register(ClubPreviewCell.self, forCellReuseIdentifier: "ClubPreviewCell")
        tableView.tableFooterView = UIView()
        tableView.refreshControl = UIRefreshControl()
        tableView.refreshControl?.addTarget(self, action: #selector(refreshData), for: .valueChanged)
    }


    /// Handles the pull-to-refresh action by re-fetching club data.
    @objc private func refreshData() {
        if isViewingOtherUser {
            fetchClubsForUser(userID: "someUserID") // Placeholder for actual userID
        } else {
            fetchUserAndClubs()
        }
    }


    // MARK: - Data Fetching for Logged-in User

    /// Fetches the current authenticated user's profile and proceeds to load their associated clubs.
    private func fetchUserAndClubs() {
        guard let currentUser = Auth.auth().currentUser else {
            print("No logged-in user.")
            return
        }

        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: currentUser.uid, as: User.self) { result in
            self.tableView.refreshControl?.endRefreshing()
            switch result {
            case .success(let data):
                self.loadClubs(for: data)
            case .failure(let error):
                print("Failed to fetch user: \(error)")
            }
        }
    }


    /// Fetches and displays all clubs associated with a given user ID (used for viewing other users).
    ///
    /// - Parameter userId: The ID of the user whose clubs should be fetched.
    func fetchUserClubs(forUserId userId: String) {
        guard !userId.isEmpty else { return }

        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: userId, as: User.self) { result in
            switch result {
            case .success(let userData):
                let ownedClubs = userData.owned_clubs ?? []
                let managedClubs = userData.managed_clubs ?? []
                let memberedClubs = userData.membered_clubs ?? []

                let group = DispatchGroup()

                // Fetch owned clubs
                group.enter()
                FirestoreManager.shared.fetchDocuments(from: Fetch.clubs, withIDs: ownedClubs, as: Club.self) { result in
                    switch result {
                    case .success(let clubs):
                        self.ownedClubs = clubs
                    case .failure(let error):
                        print("Could not fetch owned clubs: \(error)")
                    }
                    group.leave()
                }

                // Fetch managed clubs
                group.enter()
                FirestoreManager.shared.fetchDocuments(from: Fetch.clubs, withIDs: managedClubs, as: Club.self) { result in
                    switch result {
                    case .success(let clubs):
                        self.managedClubs = clubs
                    case .failure(let error):
                        print("Could not fetch managed clubs: \(error)")
                    }
                    group.leave()
                }

                // Fetch membered clubs
                group.enter()
                FirestoreManager.shared.fetchDocuments(from: Fetch.clubs, withIDs: memberedClubs, as: Club.self) { result in
                    switch result {
                    case .success(let clubs):
                        self.memberedClubs = clubs
                    case .failure(let error):
                        print("Could not fetch membered clubs: \(error)")
                    }
                    group.leave()
                }

                // Reload table view upon completion of all fetches
                group.notify(queue: .main) {
                    DispatchQueue.main.async {
                        self.tableView.reloadData()
                    }
                }

            case .failure(let error):
                print("Failed to fetch user clubs: \(error)")
            }
        }
    }


    // MARK: - Data Fetching for Another User

    /// Fetches club data for a specified user ID and loads the results into the table view.
    ///
    /// - Parameter userID: The ID of the user whose clubs are to be fetched.
    private func fetchClubsForUser(userID: String) {
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: userID, as: User.self) { result in
            self.tableView.refreshControl?.endRefreshing()
            switch result {
            case .success(let data):
                self.loadClubs(for: data)
            case .failure(let error):
                print("Failed to fetch clubs for user \(userID): \(error)")
            }
        }
    }


    // MARK: - Helper Methods

    /// Loads the club details for all IDs found in the provided user object.
    ///
    /// - Parameter user: The `User` object containing club IDs (owned, managed, membered).
    private func loadClubs(for user: User) {
        let ownedClubs = user.owned_clubs ?? []
        let managedClubs = user.managed_clubs ?? []
        let memberedClubs = user.membered_clubs ?? []

        let group = DispatchGroup()

        // Fetch owned clubs
        group.enter()
        FirestoreManager.shared.fetchDocuments(from: Fetch.clubs, withIDs: ownedClubs, as: Club.self) { result in
            switch result {
            case .success(let clubs):
                self.ownedClubs = clubs
            case .failure(let error):
                print("Could not fetch owned clubs: \(error)")
            }
            group.leave()
        }

        // Fetch managed clubs
        group.enter()
        FirestoreManager.shared.fetchDocuments(from: Fetch.clubs, withIDs: managedClubs, as: Club.self) { result in
            switch result {
            case .success(let clubs):
                self.managedClubs = clubs
            case .failure(let error):
                print("Could not fetch managed clubs: \(error)")
            }
            group.leave()
        }

        // Fetch membered clubs
        group.enter()
        FirestoreManager.shared.fetchDocuments(from: Fetch.clubs, withIDs: memberedClubs, as: Club.self) { result in
            switch result {
            case .success(let clubs):
                self.memberedClubs = clubs
            case .failure(let error):
                print("Could not fetch membered clubs: \(error)")
            }
            group.leave()
        }

        // Process fetched clubs and reload the table
        group.notify(queue: .main) {
            self.removeDuplicateClubs()
            self.tableView.reloadData()
        }
    }


    /// Removes duplicate club entries by prioritizing a user's highest association (Owned > Managed > Membered).
    private func removeDuplicateClubs() {
        // Build a dictionary of clubs to track which ones have already been added based on club ID
        var clubDict: [String: Club] = [:]

        // Add owned clubs first (highest priority)
        for club in ownedClubs {
            clubDict[club.id ?? " "] = club
        }

        // Filter managed clubs: only keep if not already marked as owned
        managedClubs = managedClubs.filter { club in
            if clubDict[club.id ?? " "] == nil {
                clubDict[club.id ?? " "] = club
                return true
            }
            return false
        }

        // Filter membered clubs: only keep if not already marked as owned or managed
        memberedClubs = memberedClubs.filter { club in
            if clubDict[club.id ?? " "] == nil {
                clubDict[club.id ?? " "] = club
                return true
            }
            return false
        }
    }


    // MARK: - Navigation

    /// Pushes the `CreateClubViewController` onto the navigation stack.
    @objc private func addClubTapped() {
        let createClubVC = CreateClubViewController()
        navigationController?.pushViewController(createClubVC, animated: true)
    }


    // MARK: - Table View Data Source

    override func numberOfSections(in tableView: UITableView) -> Int {
        return sections.count
    }


    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case 0: return ownedClubs.count
        case 1: return managedClubs.count
        case 2: return memberedClubs.count
        default: return 0
        }
    }


    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        // Hide section headers if the corresponding list is empty
        switch section {
        case 0 where ownedClubs.isEmpty: return nil
        case 1 where managedClubs.isEmpty: return nil
        case 2 where memberedClubs.isEmpty: return nil
        default: return sections[section]
        }
    }


    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "ClubPreviewCell", for: indexPath) as? ClubPreviewCell else {
            return UITableViewCell()
        }

        let club: Club
        switch indexPath.section {
        case 0: club = ownedClubs[indexPath.row]
        case 1: club = managedClubs[indexPath.row]
        case 2: club = memberedClubs[indexPath.row]
        default: fatalError("Invalid section")
        }

        cell.configure(with: club)
        return cell
    }


    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        let club: Club
        switch indexPath.section {
        case 0:
            club = ownedClubs[indexPath.row]
        case 1:
            club = managedClubs[indexPath.row]
        case 2:
            club = memberedClubs[indexPath.row]
        default:
            return
        }

        // Navigate to the profile view of the selected club
        let clubProfileVC = ClubProfileViewController(club: club)
        navigationController?.pushViewController(clubProfileVC, animated: true)
    }
}
