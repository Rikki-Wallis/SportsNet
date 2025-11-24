//
//  SportsSelectionViewController.swift
//  SportsNet
//
//  Created by Rikki on 2/11/2025.
//

import UIKit

class SportsSelectionViewController: UITableViewController {

    // MARK: - Properties

    /// The list of sports currently selected by the user.
    var selectedSports: [Sport] = []
    
    /// Closure executed when the user confirms their selection.
    var onSelectionComplete: (([Sport]) -> Void)?

    private var allSports: [Sport] = []
    private var filteredSports: [Sport] = []

    private let searchController = UISearchController(searchResultsController: nil)
    
    private var isSearching: Bool {
        // Returns true if the search bar contains text
        return !(searchController.searchBar.text?.isEmpty ?? true)
    }


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Select Sports"

        // Register cell and enable multi-selection
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "sportCell")
        tableView.allowsMultipleSelection = true

        // Populate the list of all available sports from the SportTypes enum
        allSports = SportTypes.allCases.map { Sport(id: $0.rawValue, name: $0.displayName) }

        setupNavigationBar()
        setupSearchController()
    }


    // MARK: - Setup

    /// Configures the right bar button item for the navigation bar.
    private func setupNavigationBar() {
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Done",
            style: .done,
            target: self,
            action: #selector(doneTapped)
        )
    }


    /// Configures the search controller and integrates it into the navigation bar.
    private func setupSearchController() {
        searchController.searchResultsUpdater = self
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.searchBar.placeholder = "Search sports..."
        navigationItem.searchController = searchController
        definesPresentationContext = true
    }


    // MARK: - Actions

    /// Handles the "Done" button tap, executes the completion handler, and dismisses the view.
    @objc private func doneTapped() {
        onSelectionComplete?(selectedSports)
        navigationController?.popViewController(animated: true)
    }


    // MARK: - TableView Data Source

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        // Return the count of filtered sports if searching, otherwise return all sports
        return isSearching ? filteredSports.count : allSports.count
    }


    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "sportCell", for: indexPath)
        // Determine which list to use based on the search status
        let sport = isSearching ? filteredSports[indexPath.row] : allSports[indexPath.row]

        cell.textLabel?.text = sport.name
        // Set checkmark if the sport is currently selected
        cell.accessoryType = selectedSports.contains(sport) ? .checkmark : .none

        return cell
    }


    // MARK: - TableView Delegate

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        // Determine which sport was tapped
        let sport = isSearching ? filteredSports[indexPath.row] : allSports[indexPath.row]

        // Toggle selection status
        if selectedSports.contains(sport) {
            selectedSports.removeAll { $0 == sport }
        } else {
            selectedSports.append(sport)
        }

        // Reload the row to update the checkmark accessory
        tableView.reloadRows(at: [indexPath], with: .automatic)
    }
}


// MARK: - UISearchResultsUpdating

extension SportsSelectionViewController: UISearchResultsUpdating {

    /// Called when the search bar's text changes, updating the list of filtered sports.
    func updateSearchResults(for searchController: UISearchController) {
        guard let query = searchController.searchBar.text?.lowercased(), !query.isEmpty else {
            // Clear filtering if query is empty
            filteredSports = []
            tableView.reloadData()
            return
        }

        // Filter all sports whose name contains the query string
        filteredSports = allSports.filter { sport in
            sport.name.lowercased().contains(query)
        }
        tableView.reloadData()
    }
}
