//
//  PlayersInGameViewController.swift
//  SportsNet
//
//  Created by Rikki on 9/11/2025.
//

import UIKit

public class PlayersInGameViewController: UIViewController {

    // MARK: - Class Attributes

    let game: Game

    private var acceptedPlayers: [User] = [] {
        // Update the corresponding view when the data changes
        didSet { acceptedPlayersView.updatePlayers(acceptedPlayers) }
    }
    private var pendingPlayers: [User] = [] {
        // Update the corresponding view when the data changes
        didSet { pendingPlayersView.updatePlayers(pendingPlayers) }
    }
    private var declinedPlayers: [User] = [] {
        // Update the corresponding view when the data changes
        didSet { declinedPlayersView.updatePlayers(declinedPlayers) }
    }


    // MARK: - UI Elements

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    private let acceptedLabel = UILabel()
    private let acceptedPlayersView = TeamRowView()

    private let pendingLabel = UILabel()
    private let pendingPlayersView = TeamRowView()

    private let declinedLabel = UILabel()
    private let declinedPlayersView = TeamRowView()


    // MARK: - Initialization

    /// Initializes the view controller with the game data.
    ///
    /// - Parameter game: The `Game` object containing the player RSVP lists.
    init(game: Game) {
        self.game = game
        super.init(nibName: nil, bundle: nil)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Lifecycle

    public override func viewDidLoad() {
        super.viewDidLoad()
        configureUI()
        configureLayout()
        fetchPlayers()
    }


    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // Refresh the player list whenever the view becomes visible
        fetchPlayers()
    }


    // MARK: - View Setup

    /// Configures the visual appearance and hierarchy of all UI elements.
    private func configureUI() {
        view.backgroundColor = .systemBackground
        title = "Players in Game"

        // Configure section labels' appearance
        [acceptedLabel, pendingLabel, declinedLabel].forEach {
            $0.font = .boldSystemFont(ofSize: 18)
            $0.textColor = .label
        }
        acceptedLabel.text = "Accepted"
        pendingLabel.text = "Pending"
        declinedLabel.text = "Declined"

        // Disable add functionality for all display views
        acceptedPlayersView.showAddButton = false
        pendingPlayersView.showAddButton = false
        declinedPlayersView.showAddButton = false

        // Configure stack view properties
        contentStack.axis = .vertical
        contentStack.spacing = 16
        contentStack.alignment = .fill
        contentStack.distribution = .equalSpacing

        // Add to view hierarchy
        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)

        // Add arranged subviews in logical order
        [acceptedLabel, acceptedPlayersView,
         pendingLabel, pendingPlayersView,
         declinedLabel, declinedPlayersView].forEach {
            contentStack.addArrangedSubview($0)
        }
    }


    /// Establishes the Auto Layout constraints for the scroll view and its content stack.
    private func configureLayout() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            // Scroll view pinned to the safe area edges
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            // Content stack pinned to scroll view content area with padding
            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 20),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor, constant: 16),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor, constant: -16),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -20),
            
            // Stack view width constrained to match scroll view width minus horizontal padding
            contentStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor, constant: -32)
        ])
    }


    // MARK: - Data Fetching

    /// Fetches all user profiles associated with the game and separates them based on their RSVP status.
    private func fetchPlayers() {
        // Fetch all players listed in `game.players`
        FirestoreManager.shared.fetchDocuments(
            from: Fetch.users,
            withIDs: game.players,
            as: User.self
        ) { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .success(let players):
                var accepted: [User] = []
                var pending: [User] = []
                var declined: [User] = []

                // Sort fetched players into their respective RSVP categories
                for user in players {
                    if self.game.accepted.contains(user.id ?? "") {
                        accepted.append(user)
                    } else if self.game.declined.contains(user.id ?? "") {
                        declined.append(user)
                    } else {
                        // Default to pending if not in accepted or declined lists
                        pending.append(user)
                    }
                }

                // Update the UI on the main thread
                DispatchQueue.main.async {
                    self.acceptedPlayers = accepted
                    self.pendingPlayers = pending
                    self.declinedPlayers = declined
                }

            case .failure(let error):
                print("Failed to fetch players: \(error.localizedDescription)")
            }
        }
    }
}
