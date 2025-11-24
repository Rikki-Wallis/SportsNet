//
//  ClubProfileViewController.swift
//  SportsNet
//
//  Created by Rikki on 4/11/2025.
//

import UIKit
import FirebaseAuth

// Enum for determining the user's interaction mode with the club profile.
enum ClubProfileMode {
    case viewer
    case managerEditor
    case ownerEditor
}


class ClubProfileViewController: UIViewController {

    // MARK: - Properties

    private var club: Club
    private var currentUser: User?
    private var clubFans: [User] = []
    private var clubMembers: [User] = []

    /// Defines the current permission level of the user accessing the profile.
    var profileMode: ClubProfileMode = .viewer {
        didSet {
            configureNavigationBar()
        }
    }


    // UI Components

    private let profileImageView = UIImageView()
    private let handleLabel = UILabel()
    private let descriptionLabel = UILabel()

    private let followersButton = UIButton(type: .system)
    private let followingButton = UIButton(type: .system)
    private let followButton = UIButton(type: .system)

    private let segmentedControl = UISegmentedControl(items: ["Sports", "Teams", "Schedule", "Listings"])
    private let containerView = UIView()

    // Child VCs

    private var currentVC: UIViewController?
    private var sportsVC: SportsTableViewController?
    private var teamsVC: TeamsTableViewController?
    private var listingsVC: HomeViewController?
    private var scheduleVC: HomeViewController?


    // MARK: - Initialisation

    /// Initializes the view controller with the club data.
    ///
    /// - Parameter club: The `Club` object whose profile is being displayed.
    init(club: Club) {
        self.club = club
        super.init(nibName: nil, bundle: nil)
        fetchCurrentUser()
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        setupUI()
        configureClubData()
        configureNavigationBar()
        segmentedControl.selectedSegmentIndex = 0
        segmentChanged()
    }


    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        // Use a DispatchGroup to coordinate initial data fetching
        let group = DispatchGroup()
        group.enter()

        // Fetch current user and club data
        fetchCurrentUser()
        fetchProvidedClub()
        group.leave()


        group.notify(queue: .main) {
            self.configureClubData()
            self.updateFollowButtonAppearance()
            self.segmentChanged()
        }
    }


    // MARK: - Data Fetching

    /// Fetches the authenticated user's profile data.
    private func fetchCurrentUser() {
        guard let currentAuthUser = Auth.auth().currentUser else { return }

        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: currentAuthUser.uid, as: User.self) { [weak self] result in
            switch result {
            case .success(let userData):
                DispatchQueue.main.async {
                    self?.currentUser = userData
                    self?.setupLayout()
                    self?.updateFollowButtonAppearance()
                    self?.configureForMode()
                }
            case .failure(let error):
                print("Failed to fetch current user: \(error)")
            }
        }
    }


    /// Fetches the latest club data based on the initialized club ID.
    private func fetchProvidedClub() {
        FirestoreManager.shared.fetchDocument(from: Fetch.clubs, with: club.id!, as: Club.self) { [weak self] result in
            switch result {
            case .success(let clubData):
                DispatchQueue.main.async {
                    self?.club = clubData
                    self?.setupLayout()
                    self?.updateFollowButtonAppearance()
                    self?.configureForMode()
                }
            case .failure(let error):
                print("Failed to fetch current user: \(error)")
            }
        }
    }


    // MARK: - Configuration

    /// Determines the user's interaction mode (viewer, manager, owner) based on club membership/ownership.
    private func configureForMode() {
        guard let currentUser = currentUser, let clubID = club.id else { return }

        if club.owner_id == currentUser.id {
            print("Owner mode")
            profileMode = .ownerEditor
        } else if currentUser.managed_clubs?.contains(clubID) == true {
            print("Manager mode")
            profileMode = .managerEditor
        } else {
            print("Viewer mode")
            profileMode = .viewer
        }
    }


    /// Configures the navigation bar based on the determined `profileMode`.
    private func configureNavigationBar() {
        switch profileMode {
        case .ownerEditor:
            let settingsButton = UIBarButtonItem(
                image: UIImage(systemName: "gearshape.fill"),
                style: .plain,
                target: self,
                action: #selector(didTapSettings)
            )
            settingsButton.tintColor = .label
            navigationItem.rightBarButtonItem = settingsButton
        case .managerEditor, .viewer:
            navigationItem.rightBarButtonItem = nil
        }
    }


    /// Handles the presentation of the club settings view controller.
    @objc private func didTapSettings() {
        let settingsVC = ClubSettingsTableViewController()
        settingsVC.loadClub(with: club)
        navigationController?.pushViewController(settingsVC, animated: true)
    }


    // MARK: - Setup UI

    private func setupUI() {
        // Prepare all subviews for Auto Layout
        let allViews: [UIView] = [profileImageView, handleLabel, descriptionLabel,
                                 followersButton, followingButton, followButton,
                                 segmentedControl, containerView]
        allViews.forEach { $0.translatesAutoresizingMaskIntoConstraints = false }

        // Configure view properties
        profileImageView.contentMode = .scaleAspectFill
        profileImageView.layer.cornerRadius = 50
        profileImageView.clipsToBounds = true
        profileImageView.backgroundColor = .secondarySystemBackground
        profileImageView.heightAnchor.constraint(equalToConstant: 100).isActive = true
        profileImageView.widthAnchor.constraint(equalToConstant: 100).isActive = true

        handleLabel.font = .systemFont(ofSize: 12)
        handleLabel.textColor = .secondaryLabel
        descriptionLabel.font = .systemFont(ofSize: 14)
        descriptionLabel.textColor = .label
        descriptionLabel.numberOfLines = 0
        descriptionLabel.textAlignment = .center
        handleLabel.textAlignment = .center

        followersButton.setTitleColor(.label, for: .normal)
        followingButton.setTitleColor(.label, for: .normal)
        followersButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 16)
        followingButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 16)

        followButton.setTitleColor(.systemBackground, for: .normal)
        followButton.layer.cornerRadius = 8
        followButton.heightAnchor.constraint(equalToConstant: 44).isActive = true
        followButton.addTarget(self, action: #selector(followButtonTapped), for: .touchUpInside)

        followersButton.addTarget(self, action: #selector(followersTapped), for: .touchUpInside)
        followingButton.addTarget(self, action: #selector(followingTapped), for: .touchUpInside)

        followButton.backgroundColor = .label

        segmentedControl.addTarget(self, action: #selector(segmentChanged), for: .valueChanged)

    }


    // MARK: - Layout

    private func setupLayout() {
        // Create Stacks for organizing UI elements
        let profileImageStack = UIStackView(arrangedSubviews: [profileImageView, handleLabel])
        profileImageStack.axis = .vertical
        profileImageStack.spacing = 8
        profileImageStack.translatesAutoresizingMaskIntoConstraints = false

        let followingStack = UIStackView(arrangedSubviews: [followersButton, followingButton])
        followingStack.axis = .horizontal
        followingStack.spacing = 8
        followingStack.distribution = .fillEqually
        followingStack.translatesAutoresizingMaskIntoConstraints = false

        let descriptionStack = UIStackView(arrangedSubviews: [followingStack, descriptionLabel])
        descriptionStack.axis = .vertical
        descriptionStack.spacing = 8
        descriptionStack.translatesAutoresizingMaskIntoConstraints = false

        let profileHeaderStack = UIStackView(arrangedSubviews: [profileImageStack, descriptionStack])
        profileHeaderStack.axis = .horizontal
        profileHeaderStack.spacing = 8
        profileHeaderStack.translatesAutoresizingMaskIntoConstraints = false

        // Add subviews and set constraints
        view.addSubview(profileHeaderStack)
        view.addSubview(segmentedControl)
        view.addSubview(containerView)
        view.addSubview(followButton)
        NSLayoutConstraint.activate([
            profileHeaderStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            profileHeaderStack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            profileHeaderStack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),

            followButton.topAnchor.constraint(equalTo: profileHeaderStack.bottomAnchor, constant: 8),
            followButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            followButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            followButton.heightAnchor.constraint(equalToConstant: 44),

            segmentedControl.topAnchor.constraint(equalTo: followButton.bottomAnchor, constant: 16),
            segmentedControl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            segmentedControl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            containerView.topAnchor.constraint(equalTo: segmentedControl.bottomAnchor, constant: 8),
            containerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            containerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            containerView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }


    // MARK: - Follow Status

    /// Updates the appearance of the follow button based on the current follow status.
    private func updateFollowButtonAppearance() {
        if isFollowing() {
            followButton.setTitle("Following", for: .normal)
            followButton.backgroundColor = .systemGreen
        } else {
            followButton.setTitle("Follow", for: .normal)
            followButton.backgroundColor = .label
        }
    }


    /// Checks if the current user is following the club.
    ///
    /// - Returns: `true` if the current user is following the club, otherwise `false`.
    private func isFollowing() -> Bool {
        return currentUser?.club_following?.contains(where: { $0 == club.id }) ?? false
    }


    // MARK: - Configure Data

    /// Populates the UI elements with the club's data.
    private func configureClubData() {
        self.title = club.name
        handleLabel.text = "@\(club.handle)"
        descriptionLabel.text = club.description ?? "No description yet"

        let followersCount = club.followers?.count ?? 0
        let membersCount = club.players?.count ?? 0
        followersButton.setTitle("Fans: \(followersCount)", for: .normal)
        followingButton.setTitle("Members: \(membersCount)", for: .normal)


        // Download and display the profile photo
        if let profilePhotoPath = club.profile_photo_url {
            StorageManager.shared.downloadImage(for: profilePhotoPath) { [weak self] result in
                DispatchQueue.main.async {
                    guard let self = self else { return }

                    switch result {
                    case .success(let image):
                        self.profileImageView.image = image
                        self.profileImageView.tintColor = .clear
                    case .failure(_):
                        self.profileImageView.image = UIImage(systemName: "person.crop.circle.fill")
                        self.profileImageView.tintColor = .label
                    }
                }
            }
        } else {
            profileImageView.image = UIImage(systemName: "person.crop.circle.fill")
            profileImageView.tintColor = .label
        }

    }


    // MARK: - Actions

    /// Handles the tap on the Followers/Fans button by fetching and displaying the list of fans.
    @objc private func followersTapped() {
        let listVC = UsersTableViewController()

        FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: club.followers ?? [], as: User.self) { result in
            switch result {
            case .success(let users):
                listVC.loadUsers(users: users)
                self.navigationController?.pushViewController(listVC, animated: true)
            case .failure(let error):
                print("Failed fetching fans: \(error)")
            }
        }
    }


    /// Handles the tap on the Members button by displaying the list of club members.
    @objc private func followingTapped() {
        let listVC = ClubMembersTableViewController(club: club)
        navigationController?.pushViewController(listVC, animated: true)
    }


    /// Toggles the follow status of the club by the current user.
    @objc private func followButtonTapped() {
        guard currentUser != nil else { return }
        if isFollowing() { unfollowUser() } else { followUser() }
        updateFollowButtonAppearance()
        configureClubData()
    }


    /// Executes the logic to make the current user follow the club, updating Firestore records for both.
    private func followUser() {
        // Add club to the current user's following list
        FirestoreManager.shared.appendToArray(in: Fetch.users, documentID: currentUser?.id ?? "", field: Fetch.club_following, value: club.id!) {error in
            if let error = error {
                print("Error appending following to users: \(error)")
            }
        }

        // Add user to the club's followers list
        FirestoreManager.shared.appendToArray(in: Fetch.clubs, documentID: club.id ?? "", field: Fetch.followers, value: currentUser!.id!) {error in
            if let error = error {
                print("Error appending followers to club: \(error)")
            } else {
                self.refreshClubProfile()
            }
        }
    }


    /// Executes the logic to make the current user unfollow the club, updating Firestore records for both.
    private func unfollowUser() {
        guard let currentUser = currentUser else { return }

        // Remove club from the current user's following list
        FirestoreManager.shared.removeFromArray(in: Fetch.users, documentID: currentUser.id!, field: Fetch.club_following, value: self.club.id ?? "") { error in
            if let error = error {
                print("Error removing from following: \(error)")
            }
        }

        // Remove user from the club's followers list
        FirestoreManager.shared.removeFromArray(in: Fetch.clubs, documentID: club.id!, field: Fetch.followers, value: currentUser.id!) { error in
            if let error = error {
                print("Error removing from followers: \(error)")
            } else {
                self.refreshClubProfile()
            }
        }
    }


    // MARK: - Refresh UI After Follow/Unfollow

    /// Refreshes the local club data and current user data to update the UI elements.
    private func refreshClubProfile() {
        // Fetch updated club data
        FirestoreManager.shared.fetchDocument(from: Fetch.clubs, with: club.id!, as: Club.self) { [weak self] result in
            switch result {
            case .success(let updatedClub):
                DispatchQueue.main.async {
                    self?.club = updatedClub
                    self?.configureClubData()
                    self?.updateFollowButtonAppearance()
                }
            case .failure(let error):
                print("Failed to refresh club profile: \(error)")
            }
        }

        // Also refresh the current user's following list
        guard let currentUserID = currentUser?.id else { return }
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: currentUserID, as: User.self) { [weak self] result in
            switch result {
            case .success(let updatedCurrentUser):
                DispatchQueue.main.async {
                    self?.currentUser = updatedCurrentUser
                    self?.updateFollowButtonAppearance()
                }
            case .failure(let error):
                print("Failed to refresh current user: \(error)")
            }
        }
    }


    /// Switches the currently displayed child view controller based on the segmented control selection.
    @objc private func segmentChanged() {
        // Remove the current child VC if any
        if let currentVC = currentVC {
            currentVC.willMove(toParent: nil)
            currentVC.view.removeFromSuperview()
            currentVC.removeFromParent()
        }

        switch segmentedControl.selectedSegmentIndex {
        case 0: // Sports
            if let sportsVC = sportsVC {
                showChildVC(sportsVC)
            } else {
                // Fetch sports data and instantiate VC
                FirestoreManager.shared.fetchDocuments(from: Fetch.sports, withIDs: club.played_sports ?? [], as: Sport.self) { result in
                    switch result {
                    case .success(let sports):
                        let vc = SportsTableViewController(sports: sports, club: self.club)
                        self.sportsVC = vc
                        self.showChildVC(vc)
                    case .failure(let error):
                        print("Cannot fetch user sports: \(error)")
                    }
                }
            }

        case 1: // Teams
            if let teamsVC = teamsVC {
                showChildVC(teamsVC)
            } else {
                // Instantiate Teams VC
                let vc = TeamsTableViewController(club: club, mode: profileMode)
                teamsVC = vc
                showChildVC(vc)
            }

        case 2: // Schedule
            if let scheduleVC = scheduleVC {
                showChildVC(scheduleVC)
            } else {
                // Instantiate Schedule VC
                let vc = HomeViewController(forScheduledClub: club.id ?? " ")
                scheduleVC = vc
                showChildVC(vc)
            }
        case 3: // Listings
            if let listingsVC = listingsVC {
                showChildVC(listingsVC)
            } else {
                // Instantiate Listings VC
                let vc = HomeViewController(forClubListing: club.id ?? " ")
                listingsVC = vc
                showChildVC(vc)
            }

        default:
            break
        }
    }


    /// Embeds a child view controller into the container view.
    ///
    /// - Parameter vc: The view controller to be displayed.
    private func showChildVC(_ vc: UIViewController) {
        // Wrap the child VC in a navigation controller for consistent appearance/behavior within the container
        let navController = UINavigationController(rootViewController: vc)
        addChild(navController)
        navController.view.frame = containerView.bounds
        navController.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        containerView.addSubview(navController.view)
        navController.didMove(toParent: self)
        currentVC = navController
    }
}
