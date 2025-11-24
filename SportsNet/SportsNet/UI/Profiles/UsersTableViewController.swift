//
//  UsersTableViewController.swift
//  SportsNet
//
//  Created by Rikki on 1/11/2025.
//

import UIKit


class UsersTableViewController: UITableViewController {

    // MARK: - Class Attributes

    var users: [User] = []


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        // Register the custom cell for reuse
        tableView.register(UserPreviewCell.self, forCellReuseIdentifier: UserPreviewCell.identifier)
    }


    // MARK: - Data Management

    /// Clears the existing user list, loads a new list of users, and reloads the table view.
    ///
    /// - Parameter users: The array of `User` objects to display.
    func loadUsers(users: [User]) {
        self.users.removeAll()
        self.users = users
        tableView.reloadData()
    }


    // MARK: - TableView Data Source

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return users.count
    }


    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: UserPreviewCell.identifier, for: indexPath) as? UserPreviewCell else {
            return UITableViewCell()
        }

        let user = users[indexPath.row]
        cell.configure(with: user)
        return cell
    }


    // MARK: - TableView Delegate

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        // Handle row selection by navigating to the selected user's profile
        let user = users[indexPath.row]
        let profileVC = UserProfileViewController(user: user)
        navigationController?.pushViewController(profileVC, animated: true)
    }
}
