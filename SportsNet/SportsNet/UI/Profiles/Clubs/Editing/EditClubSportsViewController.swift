//
//  EditClubSportsViewController.swift
//  SportsNet
//
//  Created by Rikki on 7/11/2025.
//

import UIKit
import FirebaseFirestore

class EditClubSportsTableViewController: UITableViewController {

    // MARK: - Class Attributes

    private var sports: [Sport] = []
    private var clubID: String


    // MARK: - Initialisation

    /// Initializes the view controller with the club's current sports and ID.
    ///
    /// - Parameters:
    ///   - sports: The list of `Sport` objects currently associated with the club.
    ///   - clubID: The unique identifier of the club document.
    init(sports: [Sport], clubID: String) {
        self.sports = sports
        self.clubID = clubID
        super.init(style: .plain)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        tableView.register(SportsTableViewCell.self, forCellReuseIdentifier: SportsTableViewCell.identifier)
        tableView.rowHeight = 60
    }


    // MARK: - UI Setup

    private func setupUI() {
        // Set up the button to add new sports
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(addSportTapped))
        // Set up the save button
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Save", style: .done, target: self, action: #selector(saveSports))
    }


    // MARK: - TableView Data Source

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return sports.count
    }


    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: SportsTableViewCell.identifier, for: indexPath) as? SportsTableViewCell else {
            return UITableViewCell()
        }
        let sport = sports[indexPath.row]
        cell.configure(with: sport, highlightURL: " ")
        return cell
    }


    // MARK: - TableView Delegate: Swipe-to-Delete

    override func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let deleteAction = UIContextualAction(style: .destructive, title: "Delete") { [weak self] _, _, completion in
            // Remove the sport from the array and update the table view
            self?.sports.remove(at: indexPath.row)
            tableView.deleteRows(at: [indexPath], with: .automatic)
            completion(true)
        }
        return UISwipeActionsConfiguration(actions: [deleteAction])
    }


    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let sport = sports[indexPath.row]
        print("Selected sport: \(sport.displayName)")
    }


    // MARK: - Actions: Add Sport

    /// Presents the SportsSelectionViewController to allow the user to select or deselect sports.
    @objc private func addSportTapped() {
        let vc = SportsSelectionViewController()
        vc.selectedSports = sports
        // Update the local sports array and reload the table when selection is complete
        vc.onSelectionComplete = { [weak self] selected in
            guard let self = self else { return }
            self.sports = selected
            self.tableView.reloadData()
        }
        let nav = UINavigationController(rootViewController: vc)
        self.present(nav, animated: true)
    }


    // MARK: - Actions: Save Sports

    /// Saves the current list of sports to the club's document in Firestore.
    @objc private func saveSports() {
        // Map the Sport objects to an array of their IDs before saving
        FirestoreManager.shared.updateFields(
            in: Fetch.clubs,
            documentID: clubID,
            fields: [Fetch.played_sports: self.sports.map { $0.id }]
        ) { [weak self] error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let error = error {
                    print("Error updating sports: \(error)")
                    // Show an alert on failure
                    let alert = UIAlertController(title: "Error", message: "Could not save sports", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "OK", style: .default))
                    self.present(alert, animated: true)
                } else {
                    print("Updated user sports")
                    self.dismiss(animated: true)
                }
            }
        }
    }
}
