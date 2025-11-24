//
//  TeamInviteCell.swift
//  SportsNet
//
//  Created by Rikki on 8/11/2025.
//

import UIKit

protocol TeamInviteNotificationCellDelegate: AnyObject {
    func teamInviteCellDidAccept(_ cell: TeamInviteNotificationCell)
    func teamInviteCellDidDecline(_ cell: TeamInviteNotificationCell)
}

class TeamInviteNotificationCell: UITableViewCell {

    // MARK: - Class Attributes

    static let identifier = "TeamInviteNotificationCell"

    private let profileImageView = UIImageView()
    private let handleLabel = UILabel()
    private let teamNameLabel = UILabel()
    private let inviteDescriptionLabel = UILabel()
    private let acceptButton = UIButton(type: .system)
    private let declineButton = UIButton(type: .system)
    private let chevronImageView = UIImageView(image: UIImage(systemName: "chevron.right"))

    private var target_user: User?
    private var team: Team?
    private var club: Club?
    private var invite: TeamInvite?
    weak var delegate: TeamInviteNotificationCellDelegate?


    // MARK: - Init

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Setup UI

    /// Configures the visual appearance and layout of all subviews within the cell.
    private func setupUI() {
        backgroundColor = .clear
        selectionStyle = .none

        // Configure profile image view appearance
        profileImageView.layer.cornerRadius = 25
        profileImageView.clipsToBounds = true
        profileImageView.contentMode = .scaleAspectFill
        profileImageView.tintColor = .label
        profileImageView.translatesAutoresizingMaskIntoConstraints = false
        profileImageView.image = UIImage(systemName: "person.circle.fill")

        // Configure labels
        handleLabel.font = .systemFont(ofSize: 14, weight: .medium)
        teamNameLabel.font = .systemFont(ofSize: 16, weight: .bold)
        inviteDescriptionLabel.font = .systemFont(ofSize: 12, weight: .regular)
        inviteDescriptionLabel.textColor = .secondaryLabel

        // Configure Accept button
        acceptButton.setImage(UIImage(systemName: "checkmark"), for: .normal)
        acceptButton.tintColor = .systemBackground
        acceptButton.layer.cornerRadius = 15
        acceptButton.clipsToBounds = true
        acceptButton.backgroundColor = .systemGreen
        acceptButton.addTarget(self, action: #selector(acceptButtonTapped), for: .touchUpInside)

        // Configure Decline button
        declineButton.setImage(UIImage(systemName: "xmark"), for: .normal)
        declineButton.tintColor = .systemBackground
        declineButton.layer.cornerRadius = 15
        declineButton.clipsToBounds = true
        declineButton.backgroundColor = .systemRed
        declineButton.addTarget(self, action: #selector(declineButtonTapped), for: .touchUpInside)

        // Set button constraints
        acceptButton.heightAnchor.constraint(equalToConstant: 30).isActive = true
        acceptButton.widthAnchor.constraint(equalToConstant: 30).isActive = true
        declineButton.heightAnchor.constraint(equalToConstant: 30).isActive = true
        declineButton.widthAnchor.constraint(equalToConstant: 30).isActive = true

        // Stack view for handle, team name, invite description
        let textStack = UIStackView(arrangedSubviews: [handleLabel, teamNameLabel, inviteDescriptionLabel])
        textStack.axis = .vertical
        textStack.spacing = 4
        textStack.translatesAutoresizingMaskIntoConstraints = false

        // Stack view for action buttons
        let buttonStack = UIStackView(arrangedSubviews: [declineButton, acceptButton])
        buttonStack.axis = .horizontal
        buttonStack.spacing = 24
        buttonStack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(profileImageView)
        contentView.addSubview(textStack)
        contentView.addSubview(buttonStack)

        // Constraints
        NSLayoutConstraint.activate([
            // Profile Image Constraints
            profileImageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            profileImageView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            profileImageView.widthAnchor.constraint(equalToConstant: 50),
            profileImageView.heightAnchor.constraint(equalToConstant: 50),

            // Text Stack Constraints
            textStack.leadingAnchor.constraint(equalTo: profileImageView.trailingAnchor, constant: 12),
            textStack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            textStack.trailingAnchor.constraint(lessThanOrEqualTo: buttonStack.leadingAnchor, constant: -12),

            // Button Stack Constraints
            buttonStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            buttonStack.centerYAnchor.constraint(equalTo: contentView.centerYAnchor, constant: 0),
        ])
    }


    // MARK: - Configuration

    /// Configures the cell by fetching the associated team, club, and user data for the invite.
    ///
    /// - Parameter invite: The `TeamInvite` object containing the IDs needed to populate the cell.
    func configureWithTeamInvite(_ invite: TeamInvite) {
        self.invite = invite
        // Fetch Team data
        FirestoreManager.shared.fetchDocument(from: Fetch.teams, with: invite.team_id, as: Team.self) { result in
            switch result {
            case .success(let team):
                self.team = team
                // Fetch Club data using the team's club ID
                FirestoreManager.shared.fetchDocument(from: Fetch.clubs, with: team.club_id, as: Club.self) { result in
                    switch result {
                    case .success(let club):
                        // Fetch Target User data
                        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: invite.target_user, as: User.self) { result in
                            switch result {
                            case .success(let user):
                                self.target_user = user
                            case .failure(let error):
                                print("Error fetch user: \(error)")
                            }}

                        // Update UI with fetched data
                        self.club = club
                        self.handleLabel.text = club.handle
                        self.teamNameLabel.text = team.name
                        self.inviteDescriptionLabel.text = "Invites you to join their team"

                        // Download and set club profile image
                        StorageManager.shared.downloadImage(for: club.profile_photo_url ?? " ") { [weak self] result in
                            switch result {
                            case .success(let image):
                                self?.profileImageView.image = image
                            case .failure(_):
                                self?.profileImageView.image = UIImage(systemName: "person.circle.fill")
                            }
                        }
                    case .failure(_):
                        print("Error fetching club")
                    }
                }
            case .failure(_):
                print("Error fetching team")
            }
        }
    }


    // MARK: - Actions

    /// Handles the user accepting the team invite, updating the invite, team, club, and user documents.
    @objc func acceptButtonTapped() {
        guard var user = target_user, let userID = user.id else { return }
        guard var team = team, let teamID = team.id else { return }
        guard var club = club, let clubID = club.id else { return }
        guard var invite = invite, let inviteID = invite.id else { return }

        // Mark invite as accepted
        invite.status = "accepted"

        // Add user to team players (if not already present)
        if !(team.players_id?.contains(userID) ?? false) {
            team.players_id?.append(userID)
        }

        // Add user to club players (if not already present)
        if !(club.players?.contains(userID) ?? false) {
            club.players?.append(userID)

            // Update the club document with the new player list
            FirestoreManager.shared.updateFields(in: Fetch.clubs, documentID: clubID, fields: ["players" : club.players ?? []])
        }

        // Add club ID to user's membered_clubs (if not already present)
        if !(user.membered_clubs?.contains(clubID) ?? false) {
            user.membered_clubs?.append(clubID)

            // Update the user document with the new club membership
            FirestoreManager.shared.setDocument(to: Fetch.users, with: userID, data: user)
        }

        // Save updated documents in Firestore
        FirestoreManager.shared.setDocument(to: "team_invites", with: inviteID, data: invite)
        FirestoreManager.shared.setDocument(to: Fetch.teams, with: teamID, data: team)
        
        // Notify delegate to handle UI change/removal
        delegate?.teamInviteCellDidAccept(self)
    }


    /// Handles the user declining the team invite, updating the invite document status.
    @objc func declineButtonTapped() {
        guard var invite = invite, let inviteID = invite.id else { return }
        
        // Mark invite as declined
        invite.status = "declined"
        FirestoreManager.shared.setDocument(to: "team_invites", with: inviteID, data: invite)
        
        // Notify delegate to handle UI change/removal
        delegate?.teamInviteCellDidDecline(self)
    }
}
