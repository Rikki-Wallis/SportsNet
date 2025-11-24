//
//  EditManagersTableViewController.swift
//  SportsNet
//
//  Created by Rikki on 7/11/2025.
//

import UIKit
import FirebaseFirestore

class EditManagersTableViewController: UITableViewController {

    // MARK: - Class Attributes

    private var club: Club
    private var managers: [User] = []
    private var owner: User?


    // MARK: - Initialisation

    /// Initializes the view controller with the club data.
    ///
    /// - Parameter club: The `Club` object whose managers are being edited.
    init(club: Club) {
        self.club = club
        super.init(style: .plain)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Edit Managers"
        tableView.register(UserPreviewCell.self, forCellReuseIdentifier: UserPreviewCell.identifier)
        tableView.rowHeight = 60

        // Set up navigation bar buttons for adding managers and dismissing
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(pickFriendsTapped))
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Done", style: .done, target: self, action: #selector(doneTapped))

        fetchUsers()
    }


    /// Dismisses the view controller.
    @objc private func doneTapped() {
        dismiss(animated: true)
    }


    // MARK: - Data Fetching

    /// Fetches the details of the club owner and current managers from Firestore.
    private func fetchUsers() {
        var userIDs = club.managers_id ?? []
        let ownerID = club.owner_id
        // Include the owner ID to fetch their details as well
        userIDs.append(ownerID)

        FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: userIDs, as: User.self) { [weak self] result in
            switch result {
            case .success(let users):
                DispatchQueue.main.async {
                    // Separate managers from the owner
                    self?.managers = users.filter { $0.id != self?.club.owner_id }
                    self?.owner = users.first(where: { $0.id == self?.club.owner_id })
                    self?.tableView.reloadData()
                }
            case .failure(let error):
                print("Error fetching users: \(error)")
            }
        }
    }


    // MARK: - TableView Data Source

    override func numberOfSections(in tableView: UITableView) -> Int { 2 }


    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case 0: return owner == nil ? 0 : 1
        case 1: return managers.count
        default: return 0
        }
    }


    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch section {
        case 0: return "Owner"
        case 1: return "Managers"
        default: return nil
        }
    }


    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: UserPreviewCell.identifier, for: indexPath) as? UserPreviewCell else {
            return UITableViewCell()
        }

        switch indexPath.section {
        case 0:
            if let owner = owner { cell.configure(with: owner) }
        case 1:
            let manager = managers[indexPath.row]
            cell.configure(with: manager)
        default: break
        }

        return cell
    }


    // MARK: - Actions: Add/Remove Managers

    /// Presents the FriendPickerViewController to select users as managers.
    ///
    /// Updates the club's `managers_id` array in Firestore and updates the `managed_clubs` array
    /// for any users who were added or removed from the manager list.
    @objc private func pickFriendsTapped() {
        let picker = FriendPickerViewController()

        // Preselect current managers in the picker view
        picker.selectedFriends = managers
        picker.onUsersPicked = { [weak self] selectedUsers in
            guard let self = self else { return }

            let previousManagers = self.managers
            self.managers = selectedUsers

            // Update club's managers_id field and save the club object
            self.club.managers_id = selectedUsers.map { $0.id ?? "" }
            guard let clubID = self.club.id else { return }

            FirestoreManager.shared.setDocument(to: Fetch.clubs, with: clubID, data: self.club) { error in
                if let error = error {
                    print("Failed to update managers: \(error)")
                }
            }

            // Determine which users were added or removed to update their respective managed_clubs lists
            let previousManagerIDs = Set(previousManagers.compactMap { $0.id })
            let newManagerIDs = Set(selectedUsers.compactMap { $0.id })

            // Users removed as managers
            let removedIDs = previousManagerIDs.subtracting(newManagerIDs)
            for userID in removedIDs {
                // Fetch the user to remove the club ID from their managed_clubs list
                FirestoreManager.shared.fetchDocument(from: Fetch.users, with: userID, as: User.self) { result in
                    switch result {
                    case .success(var user):
                        var managedClubs = user.managed_clubs ?? []
                        managedClubs.removeAll { $0 == clubID }
                        user.managed_clubs = managedClubs
                        FirestoreManager.shared.setDocument(to: Fetch.users, with: userID, data: user)
                    case .failure(let error):
                        print("Failed to fetch removed manager \(userID): \(error)")
                    }
                }
            }

            // Users added as managers
            let addedIDs = newManagerIDs.subtracting(previousManagerIDs)
            for userID in addedIDs {
                // Fetch the user to add the club ID to their managed_clubs list
                FirestoreManager.shared.fetchDocument(from: Fetch.users, with: userID, as: User.self) { result in
                    switch result {
                    case .success(var user):
                        var managedClubs = user.managed_clubs ?? []
                        if !managedClubs.contains(clubID) {
                            managedClubs.append(clubID)
                            user.managed_clubs = managedClubs
                            FirestoreManager.shared.setDocument(to: Fetch.users, with: userID, data: user)
                        }
                    case .failure(let error):
                        print("Failed to fetch added manager \(userID): \(error)")
                    }
                }
            }

            // Reload the managers section
            self.tableView.reloadSections(IndexSet(integer: 1), with: .automatic)
        }

        let nav = UINavigationController(rootViewController: picker)
        present(nav, animated: true)
    }


    // MARK: - TableView Editing

    override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        // Deletion/management of managers is handled through the Friend Picker view
        return false
    }
}
