//
//  TeamInviteTableViewController.swift
//  SportsNet
//
//  Created by Rikki on 8/11/2025.
//

import UIKit
import FirebaseAuth

final class TeamInvitesTableViewController: UITableViewController, TeamInviteNotificationCellDelegate {

    /// Notifies the view controller when a team invite has been accepted, triggering a refresh.
    ///
    /// - Parameter cell: The cell that triggered the action.
    func teamInviteCellDidAccept(_ cell: TeamInviteNotificationCell) {
        fetchTeamInvites()
    }


    /// Notifies the view controller when a team invite has been declined, triggering a refresh.
    ///
    /// - Parameter cell: The cell that triggered the action.
    func teamInviteCellDidDecline(_ cell: TeamInviteNotificationCell) {
        fetchTeamInvites()
    }


    // MARK: - Properties

    private var teamInvites: [TeamInvite] = []
    private var notificationsToUsers: [String: User] = [:]
    private var isShowingAcceptedInvites = false


    // MARK: - Init

    init() {
        super.init(style: .plain)
        print("[INIT] Initialized TeamInvitesTableViewController.")
    }


    required init?(coder: NSCoder) {
        super.init(coder: coder)
        print("[INIT] Loaded TeamInvitesTableViewController from storyboard.")
    }


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        // MARK: - UI Setup
        title = "Team Invites"
        tableView.backgroundColor = .systemBackground
        tableView.register(TeamInviteNotificationCell.self, forCellReuseIdentifier: TeamInviteNotificationCell.identifier)
        tableView.rowHeight = 80
        tableView.separatorInset = .zero

        // Setup segmented control to switch between accepted and pending invites
        let segmentedControl = UISegmentedControl(items: ["Pending", "Accepted"])
        segmentedControl.selectedSegmentIndex = 0
        segmentedControl.addTarget(self, action: #selector(segmentedControlChanged(_:)), for: .valueChanged)
        navigationItem.titleView = segmentedControl

        // MARK: - Fetch Data
        fetchTeamInvites()
    }


    // MARK: - Fetch Team Invites

    /// Fetches the current user's document to retrieve their list of team invite IDs,
    /// then fetches the associated TeamInvite documents.
    private func fetchTeamInvites() {
        guard let currentUser = Auth.auth().currentUser else {
            print("[ERROR] User is not logged in.")
            return
        }

        // Fetch the current user document
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: currentUser.uid, as: User.self) { result in
            switch result {
            case .success(let user):
                // Fetch team invites based on the IDs stored in the user document
                FirestoreManager.shared.fetchDocuments(from: "team_invites", withIDs: user.team_invites ?? [], as: TeamInvite.self) { result in
                    switch result {
                    case .success(let invites):
                        print("[FETCH SUCCESS] Retrieved \(invites.count) team invites.")
                        self.teamInvites = invites
                        self.fetchUsersForInvites()
                    case .failure(let error):
                        print("[FETCH FAILED] Error fetching team invites: \(error.localizedDescription)")
                    }
                }
            case .failure(let error):
                print("Error encounted fetching user: \(error)")
            }
        }
    }


    // MARK: - Fetch Users for Invites

    /// Fetches the user details associated with each team invite and reloads the table view.
    private func fetchUsersForInvites() {
        let userIDs = teamInvites.map { $0.target_user }

        print("[FETCH] Fetching users linked to team invites.")

        // Fetch all user documents corresponding to the invite target users
        FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: userIDs, as: User.self) { result in
            switch result {
            case .success(let users):
                print("[FETCH SUCCESS] Retrieved \(users.count) users.")

                var notifToUser: [String: User] = [:]

                // Map each invite ID to its corresponding user object
                for invite in self.teamInvites {
                    guard let inviteID = invite.id else {
                        print("[WARNING] Skipping invite with nil id")
                        continue
                    }

                    // Find the user matching the invite's target_user
                    if let user = users.first(where: { $0.id == invite.target_user }) {
                        notifToUser[inviteID] = user
                    } else {
                        print("[WARNING] No user found for invite \(inviteID) -> target_user: \(invite.target_user)")
                    }
                }

                self.notificationsToUsers = notifToUser

                DispatchQueue.main.async {
                    print("[UI UPDATE] Reloading tableView with \(self.teamInvites.count) invites.")
                    self.tableView.reloadData()
                }

            case .failure(let error):
                print("[FETCH FAILED] Could not fetch users: \(error.localizedDescription)")
            }
        }
    }


    // MARK: - Segmented Control Action

    /// Handles changes in the segmented control, updating the filter flag and reloading the table view.
    ///
    /// - Parameter sender: The `UISegmentedControl` that triggered the action.
    @objc private func segmentedControlChanged(_ sender: UISegmentedControl) {
        // Toggle the display filter: index 1 means accepted, index 0 means pending
        isShowingAcceptedInvites = sender.selectedSegmentIndex == 1
        tableView.reloadData()
    }


    // MARK: - TableView Data Source

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        // Return the count of invites matching the selected status (pending or accepted)
        if isShowingAcceptedInvites {
            return teamInvites.filter { $0.status == "accepted" }.count
        } else {
            return teamInvites.filter { $0.status == "pending" }.count
        }
    }


    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: TeamInviteNotificationCell.identifier, for: indexPath) as? TeamInviteNotificationCell else {
            print("[TABLE ERROR] Could not dequeue NotificationCell.")
            return UITableViewCell()
        }

        let invite: TeamInvite
        // Determine which invite to display based on the selected segment
        if isShowingAcceptedInvites {
            invite = teamInvites.filter { $0.status == "accepted" }[indexPath.row]
        } else {
            invite = teamInvites.filter { $0.status == "pending" }[indexPath.row]
        }

        print("Configuring cell")
        cell.configureWithTeamInvite(invite)
        cell.delegate = self
        return cell
    }


    // MARK: - TableView Delegate

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        let invite: TeamInvite
        // Get the selected invite based on the segmented control state
        if isShowingAcceptedInvites {
            invite = teamInvites.filter { $0.status == "accepted" }[indexPath.row]
        } else {
            invite = teamInvites.filter { $0.status == "pending" }[indexPath.row]
        }

        // Trigger the specific action for the tapped invite
        handleTeamInviteTap(invite)
    }


    // MARK: - Handle Team Invite Tap

    /// Implements the default action when a team invite row is tapped, typically accepting a pending invite.
    ///
    /// - Parameter teamInvite: The `TeamInvite` object that was tapped.
    private func handleTeamInviteTap(_ teamInvite: TeamInvite) {
        print("[TEAM INVITE] Team invite tapped: \(teamInvite)")

        // If the invite is pending, treat the tap as an acceptance attempt
        if teamInvite.status == "pending" {
            print("[ACCEPT] Accepting team invite: \(teamInvite)")
            acceptTeamInvite(teamInvite)
        }
    }


    /// Handles the logic for accepting a team invite, which typically involves updating the status
    /// and adding the user to the team roster (currently commented out/placeholder logic).
    ///
    /// - Parameter teamInvite: The `TeamInvite` object to be accepted.
    private func acceptTeamInvite(_ teamInvite: TeamInvite) {
        // Placeholder for accepting logic (commented out in original code)
    }


    /// Handles the logic for rejecting a team invite (currently commented out/placeholder logic).
    ///
    /// - Parameter teamInvite: The `TeamInvite` object to be rejected.
    private func rejectTeamInvite(_ teamInvite: TeamInvite) {
        // Placeholder for rejecting logic (commented out in original code)
    }
}
