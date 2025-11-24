//
//  TeamsTableViewController.swift
//  SportsNet
//
//  Created by Rikki on 5/11/2025.
//

import UIKit

class TeamsTableViewController: UITableViewController {

    // MARK: - Class Attributes

    private var teams: [Team] = []
    private var club: Club
    private let mode: ClubProfileMode

    private let refresh = UIRefreshControl()


    // MARK: - Initialisation

    /// Initializes the view controller with the club data and the current user's profile mode.
    ///
    /// - Parameters:
    ///   - club: The `Club` object associated with the teams.
    ///   - mode: The `ClubProfileMode` to determine editing permissions.
    init(club: Club, mode: ClubProfileMode) {
        self.club = club
        self.mode = mode
        super.init(style: .insetGrouped)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupRefreshControl()
        fetchTeams()
    }


    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Refresh data every time the view appears to capture new teams
        fetchTeams()
    }


    // MARK: - Setup

    /// Configures the table view and sets up the navigation bar button based on the profile mode.
    private func setupUI() {
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "TeamCell")
        tableView.tableFooterView = UIView()

        // Only show the "Add" button if the user has editing privileges
        if mode == .managerEditor || mode == .ownerEditor {
            navigationItem.rightBarButtonItem = UIBarButtonItem(
                barButtonSystemItem: .add,
                target: self,
                action: #selector(addTeamTapped)
            )
        }
    }


    /// Configures and attaches the pull-to-refresh control to the table view.
    private func setupRefreshControl() {
        refresh.tintColor = .gray
        refresh.addTarget(self, action: #selector(refreshPulled), for: .valueChanged)
        tableView.refreshControl = refresh
    }


    /// Triggers the team fetching process when the user pulls the refresh control.
    @objc private func refreshPulled() {
        fetchTeams()
    }


    // MARK: - Data Fetching

    /// Fetches the latest club data, then fetches all associated teams.
    private func fetchTeams() {
        // Step 1: Re-fetch club data to ensure the list of team IDs is current
        FirestoreManager.shared.fetchDocument(from: Fetch.clubs, with: club.id ?? "", as: Club.self) { result in
            switch result {
            case .success(let updatedClub):
                self.club = updatedClub

                // Step 2: Fetch teams using the updated list of team IDs
                FirestoreManager.shared.fetchDocuments(from: Fetch.teams, withIDs: updatedClub.teams ?? [], as: Team.self) { result in
                    DispatchQueue.main.async {
                        self.refresh.endRefreshing()
                    }

                    switch result {
                    case .success(let teams):
                        // Store and sort the fetched teams alphabetically
                        self.teams = teams.sorted(by: { $0.name.lowercased() < $1.name.lowercased() })
                        DispatchQueue.main.async {
                            self.tableView.reloadData()
                        }
                    case .failure(let error):
                        print("Failed to fetch teams: \(error)")
                    }
                }

            case .failure(let error):
                print("Failed to fetch updated club: \(error)")
                DispatchQueue.main.async {
                    self.refresh.endRefreshing()
                }
            }
        }
    }


    // MARK: - Actions

    /// Presents the view controller for creating a new team.
    @objc private func addTeamTapped() {
        let createTeamVC = CreateTeamViewController(club: club)
        navigationController?.pushViewController(createTeamVC, animated: true)
    }


    // MARK: - TableView Data Source

    override func numberOfSections(in tableView: UITableView) -> Int {
        return 1
    }


    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return teams.count
    }


    override func tableView(_ tableView: UITableView,
                            cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "TeamCell", for: indexPath)
        let team = teams[indexPath.row]
        cell.textLabel?.text = team.name
        cell.accessoryType = .disclosureIndicator
        return cell
    }


    // MARK: - TableView Delegate

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        let team = teams[indexPath.row]
        let teamProfileVC = TeamProfileTableViewController()
        teamProfileVC.setProfileMode(mode)
        teamProfileVC.loadTeam(team)

        // Navigate to the team profile using the main navigation stack of the parent
        if let clubProfileVC = self.navigationController?.parent as? ClubProfileViewController {
            clubProfileVC.navigationController?.pushViewController(teamProfileVC, animated: true)
        } else {
            print("Failed to access parent view controller for navigation")
        }
    }


    // MARK: - Editing

    override func tableView(_ tableView: UITableView,
                            canEditRowAt indexPath: IndexPath) -> Bool {
        // Editing (deletion) is only allowed for managers or the owner
        return mode == .managerEditor || mode == .ownerEditor
    }


    override func tableView(_ tableView: UITableView,
                            commit editingStyle: UITableViewCell.EditingStyle,
                            forRowAt indexPath: IndexPath) {
        guard mode == .managerEditor || mode == .ownerEditor, editingStyle == .delete else { return }

        let team = teams[indexPath.row]

        // Delete the team document from Firestore
        FirestoreManager.shared.deleteDocument(from: Fetch.teams, documentID: team.id ?? " ") { error in
            if let error = error {
                print("Failed to delete team: \(error)")
            } else {
                print("Deleted team: \(team.name)")
                // Update local data source and remove row from table view
                self.teams.remove(at: indexPath.row)
                DispatchQueue.main.async {
                    tableView.deleteRows(at: [indexPath], with: .automatic)
                }
            }
        }
    }
}
