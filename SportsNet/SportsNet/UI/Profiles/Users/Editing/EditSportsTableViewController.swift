//
//  EditSportsTableViewController.swift
//  SportsNet
//
//  Created by Rikki on 7/11/2025.
//

import UIKit
import FirebaseFirestore

class EditSportsTableViewController: UITableViewController {

    // MARK: - Class Attributes

    private var sports: [Sport] = []
    private var userID: String // User's ID to save data to Firestore


    // MARK: - Initializers

    /// Initializes the view controller with the user's current list of sports and their unique ID.
    ///
    /// - Parameters:
    ///   - sports: The current list of sports played by the user.
    ///   - userID: The unique identifier of the user.
    init(sports: [Sport], userID: String) {
        self.sports = sports
        self.userID = userID
        super.init(style: .plain)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        // Register the custom cell for displaying sports
        tableView.register(SportsTableViewCell.self, forCellReuseIdentifier: SportsTableViewCell.identifier)
        tableView.rowHeight = 60
    }


    // MARK: - UI Setup

    /// Configures the navigation bar items for adding and saving sports.
    private func setupUI() {
        // Add button to navigate to the sport selection screen
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .add, target: self, action: #selector(addSportTapped))
        // Save button to persist changes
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
        // Configure the cell with the sport data
        cell.configure(with: sport, highlightURL: " ")
        return cell
    }


    // MARK: - Swipe-to-Delete

    override func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        // Create the delete action for swipe-to-delete functionality
        let deleteAction = UIContextualAction(style: .destructive, title: "Delete") { [weak self] _, _, completion in
            self?.sports.remove(at: indexPath.row)
            tableView.deleteRows(at: [indexPath], with: .automatic)
            completion(true)
        }
        return UISwipeActionsConfiguration(actions: [deleteAction])
    }


    // MARK: - Actions

    /// Handles the tap on the add button, presenting the `SportsSelectionViewController` to choose more sports.
    @objc private func addSportTapped() {
        let vc = SportsSelectionViewController()
        vc.selectedSports = sports
        // Set a completion handler to receive and update the selected sports list
        vc.onSelectionComplete = { [weak self] selected in
            guard let self = self else { return }
            self.sports = selected
            self.tableView.reloadData()
        }
        let nav = UINavigationController(rootViewController: vc)
        self.present(nav, animated: true)
    }


    /// Saves the current list of sports to the user's document in Firestore.
    @objc private func saveSports() {
        // Map the Sport objects to an array of sport IDs for storage
        FirestoreManager.shared.updateFields(
            in: Fetch.users,
            documentID: userID,
            fields: [Fetch.played_sports: self.sports.map { $0.id }]
        ) { [weak self] error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let error = error {
                    print("Error updating sports: \(error)")
                    // Show an alert if saving fails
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


    // MARK: - TableView Delegate

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let sport = sports[indexPath.row]
        print("Selected sport: \(sport.displayName)")
    }
}
