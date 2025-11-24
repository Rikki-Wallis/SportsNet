//
//  SchedulePostCardView.swift
//  SportsNet
//
//  Created by Rikki on 22/10/2025.
//

import UIKit
import Foundation
import FirebaseAuth

enum buttonState {
    case showAccept
    case showDecline
    case showBoth
    case showNone
}

class SchedulePostCardView: PostCardView {

    // MARK: - Class Attributes

    let teamLabel = UILabel()
    let scheduleTypeLabel = UILabel()
    let dateTimeLabel = UILabel()
    let locationLabel = UILabel()
    let playersTeamView = TeamRowView()
    var buttonState: buttonState = .showNone


    // MARK: - Overridden Methods

    /// Configures and returns the view to be displayed in the bottom bar based on the current participation state of the user.
    ///
    /// - Returns: A `UIView` representing the configured bottom bar content (Accept/Decline buttons or an empty view).
    override func configureBottomBar() -> UIView {
        // Recalculate button state every time the bottom bar is configured
        configureButtonState()
        print("configureBottomBar - state: \(buttonStateDescription())")

        switch buttonState {
        case .showAccept:
            return configureAcceptBottomBar()
        case .showDecline:
            return configureDeclineBottomBar()
        case .showBoth:
            return configureBothBottomBar()
        case .showNone:
            // Return a minimal view when no buttons are needed
            let stack = UIStackView()
            stack.heightAnchor.constraint(equalToConstant: 1).isActive = true
            return stack
        }
    }


    /// Configures the card view specifically for a schedule post, setting up team, type, date, location, and invited players.
    ///
    /// - Parameter post: The `Post` data object to configure the view with.
    override func configureWithPost(_ post: Post) {
        self.post = post

        // Call super to set up base card
        super.configureWithPost(self.post)

        // Configure team label by fetching team and club display names
        if let teamName = post.team {
            FirestoreManager.shared.fetchDocument(from: Fetch.teams, with: teamName, as: Team.self) { result in
                switch result {
                case .success(let team):
                    FirestoreManager.shared.fetchDocument(from: Fetch.clubs, with: post.club ?? " ", as: Club.self) { result in
                        switch result {
                        case .success(let club):
                            DispatchQueue.main.async {
                                self.teamLabel.text = "\(club.displayName) : \(team.displayName)"
                            }
                        case .failure(let error):
                            print("Could not fetch club: \(error)")
                        }
                    }
                case .failure(let error):
                    print("Could not fetch team: \(error)")
                }
            }

            teamLabel.textColor = .systemBackground
            teamLabel.textAlignment = .center
            teamLabel.font = UIFont.boldSystemFont(ofSize: 20)
        }

        // Configure schedule type label
        if let scheduleType = post.schedule_type {
            scheduleTypeLabel.text = scheduleType == "training" ? "Schedule Training" : "Schedule A Game"
            scheduleTypeLabel.textColor = .systemBackground
            scheduleTypeLabel.textAlignment = .center
        }

        // Fetch and display players listed in the post
        if let players = post.players {
            FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: players, as: User.self) { result in
                switch result {
                case .success(let players):
                    DispatchQueue.main.async {
                        self.playersTeamView.updatePlayers(players)
                        self.playersTeamView.handleColor = .systemBackground
                        self.playersTeamView.showAddButton = false
                    }
                case .failure(let error):
                    print("Could not fetch players: \(error)")
                }
            }
        }

        // Configure date label
        if let date = post.date {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            dateTimeLabel.text = formatter.string(from: date)
            dateTimeLabel.textColor = .systemBackground
            dateTimeLabel.textAlignment = .center
        }

        // Configure location label
        if let location = post.location?.name {
            locationLabel.text = location
            locationLabel.textColor = .systemBackground
            locationLabel.textAlignment = .center
        }

        // Arrange all custom elements in a vertical stack
        let stack = UIStackView(arrangedSubviews: [teamLabel, scheduleTypeLabel, locationLabel, dateTimeLabel, playersTeamView])
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false

        // Add the stack to the content container and apply constraints
        contentContainer.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentContainer.topAnchor),
            stack.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor)
        ])
    }


    // MARK: - Bottom Bar Configuration

    /// Creates and returns a stack view containing only the 'Accept' button.
    ///
    /// - Returns: An `UIStackView` configured with an 'Accept' button.
    func configureAcceptBottomBar() -> UIStackView {
        // Create a fresh button for the 'Accept' action
        let freshAcceptButton = UIButton(type: .system)
        freshAcceptButton.setTitle("Accept", for: .normal)
        freshAcceptButton.setTitleColor(.systemBackground, for: .normal)
        freshAcceptButton.backgroundColor = .systemGreen
        freshAcceptButton.layer.cornerRadius = 8
        freshAcceptButton.clipsToBounds = true
        freshAcceptButton.translatesAutoresizingMaskIntoConstraints = false
        freshAcceptButton.addTarget(self, action: #selector(acceptButtonTapped), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [freshAcceptButton])
        stack.axis = .horizontal
        stack.spacing = 8
        stack.distribution = .fillEqually

        NSLayoutConstraint.activate([
            freshAcceptButton.heightAnchor.constraint(equalToConstant: 44)
        ])

        return stack
    }


    /// Creates and returns a stack view containing only the 'Decline' button.
    ///
    /// - Returns: An `UIStackView` configured with a 'Decline' button.
    func configureDeclineBottomBar() -> UIStackView {
        // Create a fresh button for the 'Decline' action
        let freshDeclineButton = UIButton(type: .system)
        freshDeclineButton.setTitle("Decline", for: .normal)
        freshDeclineButton.setTitleColor(.systemBackground, for: .normal)
        freshDeclineButton.backgroundColor = .systemRed
        freshDeclineButton.layer.cornerRadius = 8
        freshDeclineButton.clipsToBounds = true
        freshDeclineButton.translatesAutoresizingMaskIntoConstraints = false
        freshDeclineButton.addTarget(self, action: #selector(declineButtonTapped), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [freshDeclineButton])
        stack.axis = .horizontal
        stack.spacing = 8
        stack.distribution = .fillEqually

        NSLayoutConstraint.activate([
            freshDeclineButton.heightAnchor.constraint(equalToConstant: 44)
        ])

        return stack
    }


    /// Creates and returns a stack view containing both the 'Decline' and 'Accept' buttons.
    ///
    /// - Returns: An `UIStackView` configured with both buttons.
    func configureBothBottomBar() -> UIStackView {
        // Create fresh buttons for both actions
        let freshAcceptButton = UIButton(type: .system)
        freshAcceptButton.setTitle("Accept", for: .normal)
        freshAcceptButton.setTitleColor(.systemBackground, for: .normal)
        freshAcceptButton.backgroundColor = .systemGreen
        freshAcceptButton.layer.cornerRadius = 8
        freshAcceptButton.clipsToBounds = true
        freshAcceptButton.translatesAutoresizingMaskIntoConstraints = false
        freshAcceptButton.addTarget(self, action: #selector(acceptButtonTapped), for: .touchUpInside)

        let freshDeclineButton = UIButton(type: .system)
        freshDeclineButton.setTitle("Decline", for: .normal)
        freshDeclineButton.setTitleColor(.systemBackground, for: .normal)
        freshDeclineButton.backgroundColor = .systemRed
        freshDeclineButton.layer.cornerRadius = 8
        freshDeclineButton.clipsToBounds = true
        freshDeclineButton.translatesAutoresizingMaskIntoConstraints = false
        freshDeclineButton.addTarget(self, action: #selector(declineButtonTapped), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [freshDeclineButton, freshAcceptButton])
        stack.axis = .horizontal
        stack.spacing = 8
        stack.distribution = .fillEqually

        NSLayoutConstraint.activate([
            freshAcceptButton.heightAnchor.constraint(equalToConstant: 44),
            freshDeclineButton.heightAnchor.constraint(equalToConstant: 44)
        ])

        return stack
    }


    // MARK: - Button State

    /// Determines and sets the appropriate interaction state (`buttonState`) for the current user viewing the schedule post.
    func configureButtonState() {
        guard let currentUserID = Auth.auth().currentUser?.uid else {
            print("No current user")
            self.buttonState = .showNone
            return
        }

        // Check if the current user is an invited player
        guard let players = post.players, players.contains(currentUserID) else {
            print("User not in players list")
            self.buttonState = .showNone
            return
        }

        let isAccepted = post.accepted?.contains(currentUserID) ?? false
        let isDeclined = post.declined?.contains(currentUserID) ?? false

        // Determine which buttons to show based on current status
        if isDeclined {
            self.buttonState = .showAccept
        } else if isAccepted {
            self.buttonState = .showDecline
        } else {
            self.buttonState = .showBoth
        }

        print("Button state: \(buttonStateDescription())")
    }


    /// Returns a string representation of the current `buttonState` for logging.
    /// - Returns: A string describing the button state.
    private func buttonStateDescription() -> String {
        switch buttonState {
        case .showAccept: return "showAccept"
        case .showDecline: return "showDecline"
        case .showBoth: return "showBoth"
        case .showNone: return "showNone"
        }
    }


    // MARK: - Actions

    /// Handles the user accepting the schedule post (RSVPing yes).
    ///
    /// Adds the user to the `accepted` array, removes them from `declined`, updates the post and the related game document, and reconfigures the view.
    @objc func acceptButtonTapped() {
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }

        // Initialize arrays if nil
        if post.accepted == nil { post.accepted = [] }
        if post.declined == nil { post.declined = [] }

        // Add to accepted array and update game document if necessary
        if !(post.accepted?.contains(currentUserID) ?? false) {
            post.accepted?.append(currentUserID)
            if let gameID = post.game_id {
                FirestoreManager.shared.updateFields(in: "games", documentID: gameID, fields: ["accepted" : post.accepted])
            }
        }

        // Remove from declined array and update game document if necessary
        if let index = post.declined?.firstIndex(of: currentUserID) {
            post.declined?.remove(at: index)
            if let gameID = post.game_id {
                FirestoreManager.shared.updateFields(in: "games", documentID: gameID, fields: ["declined" : post.declined])
            }
        }

        print("User accepted")

        // Update post document
        FirestoreManager.shared.setDocument(to: Fetch.posts, with: post.id ?? " ", data: post)

        // Reconfigure the card view to reflect the new state
        reconfigure(post)
    }


    /// Handles the user declining the schedule post (RSVPing no).
    ///
    /// Adds the user to the `declined` array, removes them from `accepted`, updates the post and the related game document, and reconfigures the view.
    @objc func declineButtonTapped() {
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }

        // Initialize arrays if nil
        if post.accepted == nil { post.accepted = [] }
        if post.declined == nil { post.declined = [] }

        // Add to declined array and update game document if necessary
        if !(post.declined?.contains(currentUserID) ?? false) {
            post.declined?.append(currentUserID)
            if let gameID = post.game_id {
                FirestoreManager.shared.updateFields(in: "games", documentID: gameID, fields: ["declined" : post.declined])
            }
        }

        // Remove from accepted array and update game document if necessary
        if let index = post.accepted?.firstIndex(of: currentUserID) {
            post.accepted?.remove(at: index)
            if let gameID = post.game_id {
                FirestoreManager.shared.updateFields(in: "games", documentID: gameID, fields: ["accepted" : post.accepted])
            }
        }

        print("User declined")

        // Update post document
        FirestoreManager.shared.setDocument(to: Fetch.posts, with: post.id ?? " ", data: post)

        // Reconfigure the card view to reflect the new state
        reconfigure(post)
    }
}
