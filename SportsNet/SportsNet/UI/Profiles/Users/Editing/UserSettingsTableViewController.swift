//
//  UserSettingsTableViewController.swift
//  SportsNet
//
//  Created by Rikki on 7/10/2025.
//

import UIKit
import FirebaseAuth

// MARK: - Model

struct SettingCellModel {
    let title: String
    let handler: (() -> Void)
}


class UserSettingsTableViewController: UITableViewController {

    // MARK: - Class Attributes

    private var data = [[SettingCellModel]]()
    private let cellIdentifier = "settingsCell"


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        // Register standard table view cell
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: cellIdentifier)
        configureModels()
    }


    // MARK: - Table View Data Source

    override func numberOfSections(in tableView: UITableView) -> Int {
        return data.count
    }


    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return data[section].count
    }


    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let model = data[indexPath.section][indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: cellIdentifier, for: indexPath)
        cell.textLabel?.text = model.title
        // Add a standard disclosure indicator
        cell.accessoryType = .disclosureIndicator
        return cell
    }


    // MARK: - Table View Delegate

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let model = data[indexPath.section][indexPath.row]
        // Execute the handler closure associated with the selected cell
        model.handler()
    }


    // MARK: - Configuration

    /// Configures the array of setting models (`data`) that populate the table view.
    private func configureModels() {
        // Section 0: Profile Editing
        data.append([
            SettingCellModel(title: "Edit Profile") { [weak self] in
                self?.didTapEditProfile()
            }
        ])

        // Section 1: Sports Editing
        data.append([
            SettingCellModel(title: "Add or Remove Sports") { [weak self] in
                self?.didTapEditSports()
            }
        ])

        // Section 2: Log Out
        data.append([
            SettingCellModel(title: "Log Out") { [weak self] in
                self?.didTapLogOut()
            }
        ])
    }


    // MARK: - Handlers

    /// Presents an alert to confirm log out, then executes the log out process and navigates to the login screen upon success.
    private func didTapLogOut() {
        // Create an action sheet for confirmation
        let actionSheet = UIAlertController(title: "Log Out", message: "Are you sure you want to log out?", preferredStyle: .actionSheet)
        actionSheet.addAction(UIAlertAction(title: "Cancel", style: .cancel, handler: nil))
        actionSheet.addAction(UIAlertAction(title: "Log Out", style: .destructive, handler: { _ in
            // Attempt to log the user out
            AuthManager.shared.logOut(completion: {success in
                DispatchQueue.main.async {
                    if success {
                        // Present the login view controller modally
                        let storyboard = UIStoryboard(name: "Main", bundle: nil)
                        let loginVC = storyboard.instantiateViewController(withIdentifier: "LogInViewController") as! LogInViewController
                        loginVC.modalPresentationStyle = .fullScreen
                        self.present(loginVC, animated: true)

                        // Navigate back to the main tab and root view
                        self.navigationController?.popToRootViewController(animated: false)
                        self.tabBarController?.selectedIndex = 0

                    } else {
                        // Handle critical error during log out
                        fatalError("Could not log out user")
                    }
                }
            })
        }))

        present(actionSheet, animated: true)
    }


    /// Fetches the current user's data and played sports, then presents the `EditSportsTableViewController`.
    private func didTapEditSports() {
        guard let authUser = Auth.auth().currentUser else {return}
        // Fetch the current user details
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: authUser.uid, as: User.self) { result in
            switch result {
            case .success(let user):
                // Fetch the actual Sport objects based on the stored IDs
                FirestoreManager.shared.fetchDocuments(from: Fetch.sports, withIDs: user.played_sports ?? [], as: Sport.self) { result in
                    switch result {
                    case .success(let sports):
                        // Present the view controller for editing sports
                        let vc = EditSportsTableViewController(sports: sports, userID: user.id ?? " ")
                        vc.title = "Edit Sports"
                        let navVC = UINavigationController(rootViewController: vc)
                        navVC.modalPresentationStyle = .fullScreen
                        self.present(navVC, animated: true)
                    case .failure(let error):
                        print("Could not fetch sports: \(error)")
                    }
                }
            case .failure(let error):
                print("Could not fetch user: \(error)")
            }
        }
    }


    /// Presents the `EditProfileViewController` wrapped in a navigation controller.
    private func didTapEditProfile() {
        let vc = EditProfileViewController()
        vc.title = "Edit Profile"
        let navVC = UINavigationController(rootViewController: vc)
        navVC.modalPresentationStyle = .fullScreen
        present(navVC, animated: true)
    }
}
