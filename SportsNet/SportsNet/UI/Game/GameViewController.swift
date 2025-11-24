//
//  GameViewController.swift
//  SportsNet
//
//  Created by Rikki on 9/11/2025.
//

import UIKit
import FirebaseAuth

public enum PostStatus {
    static let completed = "completed"
    static let ongoing = "ongoing"
    static let scheduled = "scheduled"
}

public class GameViewController: UIViewController {

    // MARK: - Class Attributes

    // General Data
    var post: Post
    var game: Game?
    var mode: ClubProfileMode = .viewer
    var isEditor: Bool = false

    // Fetched Data
    var club: Club?
    var team: Team?
    var players: [User]?

    // Child View Controllers
    var playersVC: PlayersInGameViewController?
    var teamVC: TeamProfileTableViewController?
    var detailsVC: GameDetailsViewController?
    var updateVC: GameUpdateViewController?


    // MARK: - UI Elements

    // Header
    let clubProfileImage = UIImageView()
    let clubHandleLabel = UILabel()
    let clubUsernameLabel = UILabel()

    let teamUsernameLabel = UILabel()

    let statusHeadingLabel = UILabel()
    let statusIcon = UIImageView()

    let scoreHeadingLabel = UILabel()
    let scoreLabel = UILabel()

    // Navigation Control
    let segmentControl = UISegmentedControl(items: ["Players", "Team", "Details", "Update"])
    let containerView = UIView()


    // MARK: - Initialization

    /// Initializes the view controller, loading the game data associated with the post.
    ///
    /// - Parameter post: The `Post` object containing the game reference.
    init(post: Post) {
        self.post = post
        super.init(nibName: nil, bundle: nil)
        self.configureGame()
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Lifecycle

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        // UI configuration is called after data is fetched in `configureGame`
        segmentControl.selectedSegmentIndex = 0
        segmentControl.addTarget(self, action: #selector(segmentChanged(_:)), for: .valueChanged)
    }


    public override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // Refresh game data when the view reappears
        configureGame()
    }


    // MARK: - View Setup

    /// Configures the visual appearance of the header UI elements.
    private func configureUI() {
        // Ensure essential data is present before configuring UI
        guard let game = self.game, let club = self.club else { return }

        // Configure club profile image appearance and constraints
        clubProfileImage.heightAnchor.constraint(equalToConstant: 100).isActive = true
        clubProfileImage.widthAnchor.constraint(equalToConstant: 100).isActive = true
        clubProfileImage.layer.cornerRadius = 50
        clubProfileImage.clipsToBounds = true

        // Asynchronously download and set the club profile image
        if let url = club.profile_photo_url {
            StorageManager.shared.downloadImage(for: url) { result in
                switch result {
                case .success(let image):
                    self.clubProfileImage.image = image
                case .failure(_):
                    self.clubProfileImage.image = UIImage(systemName: "person.circle.fill")
                    self.clubProfileImage.tintColor = .systemBackground
                    self.clubProfileImage.backgroundColor = .label
                }
            }
        }

        // Configure club labels
        clubHandleLabel.text = "@\(club.handle)"
        clubHandleLabel.textColor = .secondaryLabel
        clubHandleLabel.textAlignment = .center
        clubHandleLabel.font = .systemFont(ofSize: 12)

        clubUsernameLabel.text = club.name
        clubUsernameLabel.textColor = .label
        clubUsernameLabel.font = .boldSystemFont(ofSize: 13)
        clubUsernameLabel.textAlignment = .center

        // Configure team name label
        guard let team = self.team else { return }
        teamUsernameLabel.text = team.name
        teamUsernameLabel.textColor = .label
        teamUsernameLabel.font = .boldSystemFont(ofSize: 30)
        teamUsernameLabel.textAlignment = .center

        // Configure status indicator icon based on game status
        statusHeadingLabel.text = "Status:"
        statusHeadingLabel.textColor = .label
        statusIcon.image = UIImage(systemName: "circle.fill")
        statusIcon.tintColor = (game.status == PostStatus.completed) ? .systemGreen :
                             (game.status == PostStatus.ongoing) ? .systemOrange : .systemRed

        // Configure score label
        scoreLabel.text = "\(game.friendly_score) - \(game.opponent_score)"
        scoreLabel.textColor = .label
        scoreLabel.font = .boldSystemFont(ofSize: 40)
        scoreLabel.textAlignment = .center

        // Apply `translatesAutoresizingMaskIntoConstraints = false` to all elements
        [clubProfileImage, clubHandleLabel, clubUsernameLabel,
         teamUsernameLabel, statusHeadingLabel, statusIcon,
         scoreHeadingLabel, scoreLabel, segmentControl, containerView].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
        }
    }


    /// Configures the Auto Layout constraints for the header and navigation container.
    private func configureLayout() {
        // Create vertical stack for profile details
        let profileStack = UIStackView(arrangedSubviews: [clubProfileImage, clubUsernameLabel, clubHandleLabel])
        profileStack.axis = .vertical
        profileStack.spacing = 8
        profileStack.translatesAutoresizingMaskIntoConstraints = false
        profileStack.widthAnchor.constraint(equalToConstant: 100).isActive = true

        // Create horizontal stack for status indicator
        let statusStack = UIStackView(arrangedSubviews: [statusHeadingLabel, statusIcon])
        statusStack.axis = .horizontal
        statusStack.spacing = 8
        statusStack.translatesAutoresizingMaskIntoConstraints = false

        // Create vertical stack for team name and score card
        let cardStack = UIStackView(arrangedSubviews: [teamUsernameLabel, scoreLabel, statusStack])
        cardStack.axis = .vertical
        cardStack.spacing = 8
        cardStack.translatesAutoresizingMaskIntoConstraints = false

        // Create horizontal stack for the entire header (Profile | Card)
        let headingStack = UIStackView(arrangedSubviews: [profileStack, cardStack])
        headingStack.axis = .horizontal
        headingStack.spacing = 32
        headingStack.translatesAutoresizingMaskIntoConstraints = false

        // Add main components to the view
        view.addSubview(headingStack)
        view.addSubview(segmentControl)
        view.addSubview(containerView)

        // Apply constraints
        NSLayoutConstraint.activate([
            // Header pinned below safe area
            headingStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            headingStack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            headingStack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),

            // Segment control below header
            segmentControl.topAnchor.constraint(equalTo: headingStack.bottomAnchor, constant: 16),
            segmentControl.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            segmentControl.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),

            // Container view fills remaining space below segment control
            containerView.topAnchor.constraint(equalTo: segmentControl.bottomAnchor, constant: 8),
            containerView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            containerView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            containerView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16)
        ])
    }
    
    /// Reconfigures the segment control based on the user's editor status.
        private func setupSegmentControl() {
            // Clear existing segments
            segmentControl.removeAllSegments()
            
            // Define all base segments
            let baseSegments = ["Players", "Team", "Details"]
            
            for (index, title) in baseSegments.enumerated() {
                segmentControl.insertSegment(withTitle: title, at: index, animated: false)
            }
            
            // Only add the "Update" segment if the user is an editor
            if isEditor {
                segmentControl.insertSegment(withTitle: "Update", at: 3, animated: false)
            }
            
            // Ensure one segment is selected (Players is always index 0)
            if segmentControl.numberOfSegments > 0 {
                segmentControl.selectedSegmentIndex = 0
            }
        }


    // MARK: - Segment Switching

    /// Handles the value change event of the segmented control.
    ///
    /// - Parameter sender: The `UISegmentedControl` that triggered the action.
    @objc private func segmentChanged(_ sender: UISegmentedControl) {
        showSegment(at: sender.selectedSegmentIndex)
    }


    /// Loads the appropriate child view controller into the container view based on the segment index.
    ///
    /// - Parameter index: The index of the segment to display (0: Players, 1: Team, 2: Details, 3: Update).
    private func showSegment(at index: Int) {
        // Remove the currently displayed child view controller
        for child in children {
            child.willMove(toParent: nil)
            child.view.removeFromSuperview()
            child.removeFromParent()
        }

        guard let game = self.game else { return }

        var selectedVC: UIViewController?

        // Instantiate the appropriate view controller based on the selected segment
        switch index {
        case 0: // Players
            let vc = PlayersInGameViewController(game: game)
            self.playersVC = vc
            selectedVC = vc
        case 1: // Team
            guard let team = self.team else {return}
            let vc = TeamProfileTableViewController()
            vc.loadTeam(team)
            self.teamVC = vc
            selectedVC = vc
        case 2: // Details
            let vc = GameDetailsViewController(game: game)
            self.detailsVC = vc
            selectedVC = vc
        case 3: // Update
            let vc = GameUpdateViewController(game: game, team: team)
            self.updateVC = vc
            selectedVC = vc
        default:
            break
        }

        guard let selected = selectedVC else { return }

        // Embed the new child view controller
        addChild(selected)
        containerView.addSubview(selected.view)
        selected.view.translatesAutoresizingMaskIntoConstraints = false

        // Pin the child view to the container view's edges
        NSLayoutConstraint.activate([
            selected.view.topAnchor.constraint(equalTo: containerView.topAnchor),
            selected.view.bottomAnchor.constraint(equalTo: containerView.bottomAnchor),
            selected.view.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            selected.view.trailingAnchor.constraint(equalTo: containerView.trailingAnchor)
        ])

        selected.didMove(toParent: self)
    }


    // MARK: - Data Loading

    /// Determines the current user's role (editor/viewer) based on club ownership and management.
    private func configureMode() {
        guard let currentUser = Auth.auth().currentUser, let club = self.club else {
            self.mode = .viewer
            return
        }

        // Check for manager status
        if club.managers_id?.contains(currentUser.uid) == true {
            self.mode = .managerEditor
            self.isEditor = true
        // Check for owner status
        } else if currentUser.uid == club.owner_id {
            self.mode = .ownerEditor
            self.isEditor = true
        } else {
            self.mode = .viewer
            self.isEditor = false
        }
    }


    /// Fetches the `Game`, `Team`, and `Club` data associated with the post.
    private func configureGame() {
        guard let game_id = post.game_id else { return }

            // Fetch the core game document
            FirestoreManager.shared.fetchDocument(from: "games", with: game_id, as: Game.self) { result in
                switch result {
                case .success(let game):
                    self.game = game

                    let group = DispatchGroup()

                    // Fetch the associated team
                    group.enter()
                    FirestoreManager.shared.fetchDocument(from: Fetch.teams, with: game.team_id, as: Team.self) { result in
                        if case .success(let team) = result {
                            self.team = team
                        }
                        group.leave()
                    }

                    // Fetch the associated club
                    group.enter()
                    FirestoreManager.shared.fetchDocument(from: Fetch.clubs, with: game.club_id, as: Club.self) { result in
                        if case .success(let club) = result {
                            self.club = club
                        }
                        group.leave()
                    }

                    // Once both team and club are fetched, update UI and mode
                    group.notify(queue: .main) {
                        self.configureMode() // 1. Determine editor status
                        self.setupSegmentControl() // 2. Configure segments based on editor status
                        self.configureUI()
                        self.configureLayout()
                        self.showSegment(at: self.segmentControl.selectedSegmentIndex)
                    }

                case .failure(let error):
                    print("Failed fetching game: \(error)")
                }
            }
        }
}
