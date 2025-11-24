//
//  ClubsTableViewController.swift
//  SportsNet
//
//  Created by Rikki on 1/11/2025.
//
import UIKit


class ClubsTableViewController: UITableViewController {

    // MARK: - Class Attributes

    var clubs: [Club] = []


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        // Register the custom cell type for displaying club previews
        tableView.register(ClubPreviewCell.self, forCellReuseIdentifier: ClubPreviewCell.identifier)
    }


    // MARK: - Data Management

    /// Clears the existing clubs, sets the table view's data source with new clubs, and reloads the table.
    ///
    /// - Parameter clubs: An array of `Club` objects to be displayed.
    func loadClubs(clubs: [Club]) {
        self.clubs.removeAll()
        self.clubs = clubs
        tableView.reloadData()
    }


    // MARK: - TableView Data Source

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return clubs.count
    }


    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: ClubPreviewCell.identifier, for: indexPath) as? ClubPreviewCell else {
            return UITableViewCell()
        }

        let club = clubs[indexPath.row]
        cell.configure(with: club)
        return cell
    }


    // MARK: - TableView Delegate (Row Selection)

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let club = clubs[indexPath.row]
        // Navigate to the profile view for the selected club
        let profileVC = ClubProfileViewController(club: club)
        navigationController?.pushViewController(profileVC, animated: true)
    }
}
