//
//  ClubMemberTableViewController.swift
//  SportsNet
//
//  Created by Rikki on 8/11/2025.
//

import UIKit
import FirebaseFirestore

class ClubMembersTableViewController: UITableViewController {

    // MARK: - Class Attributes

    private var club: Club
    private var owner: User?
    private var managers: [User] = []
    private var members: [User] = []


    // MARK: - Initialisation

    /// Initializes the view controller to display the members of a specific club.
    ///
    /// - Parameter club: The `Club` object whose membership list will be displayed.
    init(club: Club) {
        self.club = club
        super.init(style: .grouped)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Club Members"
        tableView.register(UserPreviewCell.self, forCellReuseIdentifier: UserPreviewCell.identifier)
        tableView.rowHeight = 60

        fetchAllUsers()
    }


    // MARK: - Data Fetching

    /// Fetches the details for the club owner, managers, and regular members concurrently
    /// using `DispatchGroup` and reloads the table view upon completion.
    private func fetchAllUsers() {
        let group = DispatchGroup()

        // Fetch owner details
        group.enter()
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: club.owner_id, as: User.self) { [weak self] result in
            defer { group.leave() }
            switch result {
            case .success(let user):
                self?.owner = user
            case .failure(let error):
                print("Failed fetching owner: \(error)")
            }
        }

        // Fetch managers' details if manager IDs exist
        if let managerIDs = club.managers_id, !managerIDs.isEmpty {
            group.enter()
            FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: managerIDs, as: User.self) { [weak self] result in
                defer { group.leave() }
                switch result {
                case .success(let users):
                    self?.managers = users
                case .failure(let error):
                    print("Failed fetching managers: \(error)")
                }
            }
        }

        // Fetch members' details if player IDs exist
        if let memberIDs = club.players, !memberIDs.isEmpty {
            group.enter()
            FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: memberIDs, as: User.self) { [weak self] result in
                defer { group.leave() }
                switch result {
                case .success(let users):
                    self?.members = users
                case .failure(let error):
                    print("Failed fetching members: \(error)")
                }
            }
        }

        // Reload the table view once all fetches are complete
        group.notify(queue: .main) { [weak self] in
            self?.tableView.reloadData()
        }
    }


    // MARK: - TableView Data Source

    override func numberOfSections(in tableView: UITableView) -> Int { 3 }


    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch section {
        case 0: return owner == nil ? 0 : 1
        case 1: return managers.count
        case 2: return members.count
        default: return 0
        }
    }


    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch section {
        case 0: return "Owner"
        case 1: return "Managers"
        case 2: return "Members"
        default: return nil
        }
    }


    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: UserPreviewCell.identifier, for: indexPath) as? UserPreviewCell else {
            return UITableViewCell()
        }

        // Configure the cell based on the section (Owner, Manager, or Member)
        switch indexPath.section {
        case 0:
            if let owner = owner { cell.configure(with: owner) }
        case 1:
            let manager = managers[indexPath.row]
            cell.configure(with: manager)
        case 2:
            let member = members[indexPath.row]
            cell.configure(with: member)
        default:
            break
        }

        return cell
    }
}
