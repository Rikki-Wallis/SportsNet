import UIKit
import FirebaseAuth

class UserProfileViewController: UIViewController {

    // MARK: - Class Attributes

    private var user: User
    private var currentUser: User?
    private var userFollowers: [User] = []
    private var userFollowing: [User] = []


    // MARK: - UI Components

    private let profileImageView = UIImageView()
    private let handleLabel = UILabel()
    private let descriptionLabel = UILabel()

    private let followersButton = UIButton(type: .system)
    private let followingButton = UIButton(type: .system)
    private let followButton = UIButton(type: .system)

    private let segmentedControl = UISegmentedControl(items: ["Sports", "Posts", "Clubs", "Listings"])
    private let containerView = UIView()


    // MARK: - Child View Controllers

    private var currentVC: UIViewController?
    private var sportsVC: SportsTableViewController?
    private var postsVC: HomeViewController?
    private var listingsVC: HomeViewController?
    private var clubsVC: ManageClubTableViewController?


    // MARK: - Initializers

    /// Initializes the view controller with a specific user's profile data.
    ///
    /// - Parameter user: The `User` object whose profile is being viewed.
    init(user: User) {
        print("In other init instead")
        self.user = user
        super.init(nibName: nil, bundle: nil)
        fetchCurrentUser()
    }


    required init?(coder: NSCoder) {
        // Placeholder user for required initializer, will be overwritten by data fetching.
        self.user = User(email: "l", password: "c", handle: "s", username: "s", id: "sd")
        print("in init")
        super.init(coder: coder)

        guard let authUser = Auth.auth().currentUser else { return }

        print("Fetching user document")
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: authUser.uid, as: User.self) { result in
            switch result {
            case .success(let user):
                print("Assigning user")
                self.user = user
            case .failure(let error):
                print("error fetching user: \(error)")
            }
        }

        fetchCurrentUser()
    }


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        setupUI()
        configureUserData()
        // Load the initial segmented view
        segmentChanged()
    }


    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        let group = DispatchGroup()
        group.enter()

        // Fetch current user details
        fetchCurrentUser()
        fetchProvidedUser()

        // Convert follower IDs to User structs
        FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: user.followers ?? [], as: User.self) { result in
            switch result {
            case .success(let users):
                self.userFollowers = users
            case .failure(let error):
                print("Failed fetching user followers: \(error)")
            }
        }

        // Convert following IDs to User structs
        FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: user.following ?? [], as: User.self) { result in
            switch result{
            case .success(let users):
                self.userFollowing = users
            case .failure(let error):
                print("Failed fetching user followers: \(error)")
            }
        }
        group.leave()


        group.notify(queue: .main) {
            self.configureUserData()
            self.updateFollowButtonAppearance()
            self.segmentChanged()
        }
    }


    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshUserProfileData()
    }


    // MARK: - Data Fetching

    /// Fetches the details of the currently logged-in user from Firestore to populate `currentUser`.
    private func fetchCurrentUser() {
        guard let currentAuthUser = Auth.auth().currentUser else { return }

        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: currentAuthUser.uid, as: User.self) { [weak self] result in
            switch result {
            case .success(let userData):
                DispatchQueue.main.async {
                    self?.currentUser = userData
                    // Setup layout once current user is confirmed for follow button logic
                    self?.setupLayout()
                    self?.updateFollowButtonAppearance()
                }
            case .failure(let error):
                print("Failed to fetch current user: \(error)")
            }
        }
    }


    /// Fetches the latest profile details for the user whose profile is currently being viewed.
    private func fetchProvidedUser() {
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: user.id!, as: User.self) { [weak self] result in
            switch result {
            case .success(let userData):
                DispatchQueue.main.async {
                    self?.user = userData
                    self?.setupLayout()
                    self?.updateFollowButtonAppearance()
                }
            case .failure(let error):
                print("Failed to fetch current user: \(error)")
            }
        }
    }


    /// Refreshes both the viewed user's profile data and the current logged-in user's data.
    private func refreshUserProfileData() {
        guard let currentUserID = currentUser?.id else { return }

        // Fetch the user whose profile is being viewed
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: user.id!, as: User.self) { [weak self] result in
            switch result {
            case .success(let updatedUser):
                DispatchQueue.main.async {
                    self?.user = updatedUser
                    self?.configureUserData()
                    self?.updateFollowButtonAppearance()
                    // Refresh child VCs if needed
                    self?.segmentChanged()
                }
            case .failure(let error):
                print("Failed to refresh user profile: \(error)")
            }
        }

        // Fetch the current logged-in user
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


    // MARK: - UI Setup

    /// Configures the visual appearance and properties of all UI components.
    private func setupUI() {
        let allViews: [UIView] = [profileImageView, handleLabel, descriptionLabel,
                                  followersButton, followingButton, followButton,
                                  segmentedControl, containerView]
        allViews.forEach { $0.translatesAutoresizingMaskIntoConstraints = false }

        // Configure profile image view
        profileImageView.contentMode = .scaleAspectFill
        profileImageView.layer.cornerRadius = 50
        profileImageView.clipsToBounds = true
        profileImageView.backgroundColor = .secondarySystemBackground
        profileImageView.heightAnchor.constraint(equalToConstant: 100).isActive = true
        profileImageView.widthAnchor.constraint(equalToConstant: 100).isActive = true

        // Configure labels
        handleLabel.font = .systemFont(ofSize: 12)
        handleLabel.textColor = .secondaryLabel
        descriptionLabel.font = .systemFont(ofSize: 14)
        descriptionLabel.textColor = .label
        descriptionLabel.numberOfLines = 0
        descriptionLabel.textAlignment = .center
        handleLabel.textAlignment = .center

        // Configure follower/following buttons
        followersButton.setTitleColor(.label, for: .normal)
        followingButton.setTitleColor(.label, for: .normal)
        followersButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 16)
        followingButton.titleLabel?.font = UIFont.boldSystemFont(ofSize: 16)

        // Configure follow button
        followButton.setTitleColor(.systemBackground, for: .normal)
        followButton.layer.cornerRadius = 8
        followButton.heightAnchor.constraint(equalToConstant: 44).isActive = true
        followButton.addTarget(self, action: #selector(followButtonTapped), for: .touchUpInside)

        // Add targets to stat buttons
        followersButton.addTarget(self, action: #selector(followersTapped), for: .touchUpInside)
        followingButton.addTarget(self, action: #selector(followingTapped), for: .touchUpInside)

        followButton.backgroundColor = .label

        // Configure segmented control
        segmentedControl.selectedSegmentIndex = 0
        segmentedControl.addTarget(self, action: #selector(segmentChanged), for: .valueChanged)

    }


    // MARK: - Layout

    /// Sets up the constraints and view hierarchy for the profile page.
    private func setupLayout() {

        // Create Stacks (keep your layout exactly)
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

        view.addSubview(profileHeaderStack)
        view.addSubview(segmentedControl)
        view.addSubview(containerView)

        print("user.id: \(user.id ?? "nil"),     currentUser?.id: \(currentUser?.id ?? "nil")")
        // If the profile is not the current user, show the follow button
        if user.id != currentUser?.id {
            print("Showing button")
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
        } else {
            print("Not Showing Button")
            NSLayoutConstraint.activate([
                profileHeaderStack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
                profileHeaderStack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
                profileHeaderStack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),

                segmentedControl.topAnchor.constraint(equalTo: profileHeaderStack.bottomAnchor, constant: 16),
                segmentedControl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
                segmentedControl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

                containerView.topAnchor.constraint(equalTo: segmentedControl.bottomAnchor, constant: 8),
                containerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                containerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                containerView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
                ])
        }

    }


    // MARK: - Follow Logic

    /// Updates the appearance of the follow button based on the current following status.
    private func updateFollowButtonAppearance() {
        if isFollowing() {
            followButton.setTitle("Following", for: .normal)
            followButton.backgroundColor = .systemGreen
        } else {
            followButton.setTitle("Follow", for: .normal)
            followButton.backgroundColor = .label
        }
    }


    /// Checks if the current user is following the profile user.
    ///
    /// - Returns: `true` if the current user is following the profile user, otherwise `false`.
    private func isFollowing() -> Bool {
        return currentUser?.following?.contains(where: { $0 == user.id }) ?? false
    }


    // MARK: - Configure Data

    /// Populates the UI components with the current user's data, including profile image and follower counts.
    private func configureUserData() {
        self.navigationItem.title = user.username
        handleLabel.text = "@\(user.handle)"
        descriptionLabel.text = user.description ?? "No description yet"

        let followersCount = user.followers?.count ?? 0
        let followingCount = user.following?.count ?? 0
        followersButton.setTitle("Followers: \(followersCount)", for: .normal)
        followingButton.setTitle("Following: \(followingCount)", for: .normal)

        // Load profile image from storage
        if let path = user.profile_photo_url {
            StorageManager.shared.downloadImage(for: path) { [weak self] result in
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

    /// Handles the tap on the followers button, pushing a list of followers.
    @objc private func followersTapped() {
        let listVC = UsersTableViewController()
        listVC.loadUsers(users: self.userFollowers)
        navigationController?.pushViewController(listVC, animated: true)
    }


    /// Handles the tap on the following button, pushing a list of users the profile user is following.
    @objc private func followingTapped() {
        let listVC = UsersTableViewController()
        listVC.loadUsers(users: self.userFollowing)
        navigationController?.pushViewController(listVC, animated: true)
    }


    /// Toggles the follow status between the current user and the profile user.
    @objc private func followButtonTapped() {
        guard currentUser != nil else { return }
        if isFollowing() { unfollowUser() } else { followUser() }
        updateFollowButtonAppearance()
        configureUserData()
    }


    /// Initiates the action to follow the profile user.
    private func followUser() {
        // Add to the current user's following list
        FirestoreManager.shared.appendToArray(in: Fetch.users, documentID: currentUser?.id ?? "", field: Fetch.following, value: user.id!) {error in
            if let error = error {
                print("Error appending following to users: \(error)")
            }
        }

        // Add the current user to the profile user's followers list
        FirestoreManager.shared.appendToArray(in: Fetch.users, documentID: user.id ?? "", field: Fetch.followers, value: currentUser!.id!) {error in
            if let error = error {
                print("Error appending followers to user: \(error)")
            } else {
                self.refreshUserProfile()
            }
        }
    }


    /// Initiates the action to unfollow the profile user.
    private func unfollowUser() {
        guard let currentUser = currentUser else { return }

        // Remove from the current user's following list
        FirestoreManager.shared.removeFromArray(in: Fetch.users, documentID: currentUser.id!, field: Fetch.following, value: self.user.id ?? "") { error in
            if let error = error {
                print("Error removing from following: \(error)")
            }
        }

        // Remove the current user from the profile user's followers list
        FirestoreManager.shared.removeFromArray(in: Fetch.users, documentID: user.id!, field: Fetch.followers, value: currentUser.id!) { error in
            if let error = error {
                print("Error removing from followers: \(error)")
            } else {
                self.refreshUserProfile()
            }
        }
    }


    // MARK: - Refresh UI After Follow/Unfollow

    /// Refreshes data for both the profile user and the current user after a follow/unfollow action.
    private func refreshUserProfile() {
        // Fetch the updated profile user
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: user.id!, as: User.self) { [weak self] result in
            switch result {
            case .success(let updatedUser):
                DispatchQueue.main.async {
                    self?.user = updatedUser
                    self?.configureUserData()
                    self?.updateFollowButtonAppearance()
                }
            case .failure(let error):
                print("Failed to refresh user profile: \(error)")
            }
        }

        // Fetch the updated current user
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


    /// Handles the segmented control value change by displaying the correct child view controller.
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
                // Fetch the user's played sports
                FirestoreManager.shared.fetchDocuments(from: Fetch.sports, withIDs: user.played_sports ?? [], as: Sport.self) { result in
                    switch result {
                    case .success(let sports):
                        let vc = SportsTableViewController(sports: sports, user: self.user)
                        self.sportsVC = vc
                        self.showChildVC(vc)
                    case .failure(let error):
                        print("Cannot fetch user sports: \(error)")
                    }
                }
            }

        case 1: // Posts
            if let postsVC = postsVC {
                showChildVC(postsVC)
            } else {
                // Initialize HomeViewController filtered by the profile user's ID
                let vc = HomeViewController(profileUserID: user.id ?? "")
                postsVC = vc
                showChildVC(vc)
            }

        case 2: // Clubs
            if let clubsVC = clubsVC {
                showChildVC(clubsVC)
            } else {
                // Initialize ManageClubTableViewController to show the user's clubs
                let vc = ManageClubTableViewController()
                vc.isViewingOtherUser = true
                vc.fetchUserClubs(forUserId: user.id ?? "")
                self.clubsVC = vc
                showChildVC(vc)
            }

        case 3: // Listings
            if let listingsVC = listingsVC {
                showChildVC(listingsVC)
            } else {
                // Initialize HomeViewController filtered for the user's listings
                let vc = HomeViewController(userListingsOnly: user.id ?? "")
                listingsVC = vc
                showChildVC(vc)
            }

        default:
            break
        }
    }


    /// Adds a view controller as a child to the container view.
    ///
    /// - Parameter vc: The view controller to be displayed.
    private func showChildVC(_ vc: UIViewController) {
        addChild(vc)
        vc.view.frame = containerView.bounds
        vc.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        containerView.addSubview(vc.view)
        vc.didMove(toParent: self)
        currentVC = vc
    }

}
