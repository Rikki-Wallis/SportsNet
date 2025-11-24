//
//  ClubSettingsTableViewController.swift
//  SportsNet
//
//  Created by Rikki on 7/11/2025.
//


import UIKit
import FirebaseAuth

class ClubSettingsTableViewController: UITableViewController {

    // MARK: - Class Attributes

    private var data = [[SettingCellModel]]()
    private let cellIdentifier = "settingsCell"
    private var club: Club?


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: cellIdentifier)
        configureModels()
    }


    // MARK: - TableView Data Source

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
        cell.accessoryType = .disclosureIndicator
        return cell
    }


    // MARK: - TableView Delegate

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let model = data[indexPath.section][indexPath.row]
        model.handler()
    }


    // MARK: - Configuration

    /// Defines and structures the settings options into sections for the table view.
    private func configureModels() {
        data.append([
            SettingCellModel(title: "Edit Club") { [weak self] in
                self?.didTapEditClub()
            }
        ])

        data.append([
            SettingCellModel(title: "Add or Remove Sports") { [weak self] in
                self?.didTapEditSports()
            }
        ])

        data.append([
            SettingCellModel(title: "Add or Remove Club Managers") { [weak self] in
                self?.didTapEditManagers()
            }
        ])
    }


    /// Stores the provided Club model to be used for subsequent settings views.
    ///
    /// - Parameter club: The `Club` data model whose settings are being managed.
    func loadClub(with club: Club) {
        self.club = club
    }


    // MARK: - Handlers

    /// Presents the view controller for editing the club's associated sports.
    private func didTapEditSports() {
        guard let club = self.club, let clubID = club.id else {return}

        // Fetch the details of the sports currently played by the club
        FirestoreManager.shared.fetchDocuments(from: Fetch.sports, withIDs: club.played_sports ?? [], as: Sport.self) { result in
            switch result {
            case .success(let sports):
                let vc = EditClubSportsTableViewController(sports: sports, clubID: clubID)
                vc.title = "Edit Sports"
                let navVC = UINavigationController(rootViewController: vc)
                navVC.modalPresentationStyle = .fullScreen
                self.present(navVC, animated: true)
            case .failure(let error):
                print("Could not fetch sports: \(error)")
            }
        }
    }


    /// Presents the view controller for editing the club's managers.
    private func didTapEditManagers() {
        guard let club = self.club else {return}
        let vc = EditManagersTableViewController(club: club)
        vc.title = "Edit Managers"
        let navVC = UINavigationController(rootViewController: vc)
        navVC.modalPresentationStyle = .fullScreen
        self.present(navVC, animated: true)
    }


    /// Presents the view controller for editing the main club details (name, handle, description).
    private func didTapEditClub() {
        guard let club = self.club else {return}
        let vc = EditClubViewController()
        vc.loadClub(with: club)
        vc.title = "Edit Club"
        let navVC = UINavigationController(rootViewController: vc)
        navVC.modalPresentationStyle = .fullScreen
        present(navVC, animated: true)
    }
}
