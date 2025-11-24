import UIKit
import FirebaseAuth

enum HomeViewMode {
    case feed
    case profile(userID: String)
    case userListings(userID: String)
    case providedListings(listings: [Post])
    case clubScheduled(clubID: String)
    case clubListings(clubID: String)
}

class HomeViewController: UIViewController, PostCardViewDelegate {

    // MARK: - PostCardViewDelegate

    /// Handles the action when the 'View Post' button is tapped on a PostCardView.
    ///
    /// Navigates to the appropriate view controller based on the post type.
    /// - Parameter post: The `Post` associated with the tapped card.
    func didTapViewPost(for post: Post) {
        if post.post_type == "schedule", post.schedule_type == "game" {
            let nextVC = GameViewController(post: post)
            navigationController?.pushViewController(nextVC, animated: true)
        }
    }


    /// Handles the action when the 'Like' button is tapped on a PostCardView.
    ///
    /// - Parameter post: The `Post` associated with the tapped card.
    func didTapLike(post: Post) {
        return
    }


    /// Handles the action when the 'Comment' button is tapped on a PostCardView.
    ///
    /// Pushes the `CommentViewController` onto the navigation stack.
    /// - Parameter post: The `Post` associated with the tapped card.
    func didTapComment(post: Post) {
        print("Registering here")
        // Create an instance of CommentViewController with the post
        let commentViewController = CommentViewController(post: post)

        // Push CommentViewController
        navigationController?.pushViewController(commentViewController, animated: true)
    }


    // MARK: - Class Attributes

    public var posts: [Post] = []
    private var postHeights: [String: CGFloat] = [:]
    private var currentUserID: String?
    private var mode: HomeViewMode = .feed
    private var hasLoadedPostsOnce = false


    private let collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumLineSpacing = 16
        layout.sectionInset = UIEdgeInsets(top: 16, left: 16, bottom: 16, right: 16)
        let collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.register(PostCollectionViewCell.self, forCellWithReuseIdentifier: PostCollectionViewCell.identifier)
        collectionView.backgroundColor = .systemBackground
        return collectionView
    }()


    // MARK: - Initialization

    /// Initializes the controller to display posts for a specific user's profile.
    ///
    /// - Parameter profileUserID: The ID of the user whose profile posts should be displayed.
    convenience init(profileUserID: String) {
        self.init()
        self.mode = .profile(userID: profileUserID)
    }


    /// Initializes the controller to display only listings posted by a specific user.
    ///
    /// - Parameter userID: The ID of the user whose listings should be displayed.
    convenience init(userListingsOnly userID: String) {
        self.init()
        self.mode = .userListings(userID: userID)
    }


    /// Initializes the controller to display a predefined list of posts.
    ///
    /// - Parameter posts: An array of `Post` objects to display immediately.
    convenience init(with posts: [Post]) {
        self.init()
        self.mode = .providedListings(listings: posts)
        self.posts = posts
    }


    /// Initializes the controller to display scheduled events for a specific club.
    ///
    /// - Parameter clubID: The ID of the club whose scheduled events should be shown.
    convenience init(forScheduledClub clubID: String) {
        self.init()
        self.mode = .clubScheduled(clubID: clubID)
    }


    /// Initializes the controller to display listings for a specific club.
    ///
    /// - Parameter clubID: The ID of the club whose listings should be shown.
    convenience init(forClubListing clubID: String) {
        self.init()
        self.mode = .clubListings(clubID: clubID)
    }


    /// Replaces the current posts with a new list and reloads the collection view.
    ///
    /// - Parameter posts: The new array of `Post` objects to display.
    func reloadData(with posts: [Post]) {
        self.posts = posts
        self.collectionView.reloadData()
    }


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        view.addSubview(collectionView)
        collectionView.delegate = self
        collectionView.dataSource = self
        let refreshControl = UIRefreshControl()
        refreshControl.addTarget(self, action: #selector(handleRefresh(_:)), for: .valueChanged)
        collectionView.refreshControl = refreshControl
    }


    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        collectionView.frame = view.bounds
    }


    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        handleNotAuthenticated()
    }


    // MARK: - Authentication

    /// Checks for user authentication and handles the initial data load or login presentation.
    private func handleNotAuthenticated() {
        if let currentUser = Auth.auth().currentUser {
            self.currentUserID = currentUser.uid

            // Load posts only the first time the view appears, or when explicitly refreshed
            if !hasLoadedPostsOnce {
                loadPosts()
                hasLoadedPostsOnce = true
            }
            // Check if user needs to complete additional profile details
            handleAdditionalDetails()
        } else {
            // User is not logged in, present login screen
            let storyboard = UIStoryboard(name: "Main", bundle: nil)
            let loginVC = storyboard.instantiateViewController(withIdentifier: "LogInViewController") as! LogInViewController
            loginVC.modalPresentationStyle = .fullScreen
            present(loginVC, animated: false)
        }
    }


    // MARK: - Profile Completion

    /// Checks if the current user needs to fill out additional profile details (e.g., played sports).
    private func handleAdditionalDetails() {
        guard let userID = self.currentUserID else { return }
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: userID, as: User.self) { [weak self] result in
            switch result {
            case .success(let user):
                // If played_sports is nil, prompt the user for additional details
                if user.played_sports == nil {
                    DispatchQueue.main.async {
                        let addDetailsVC = AddDetailsViewController()
                        let navController = UINavigationController(rootViewController: addDetailsVC)
                        navController.modalPresentationStyle = .fullScreen
                        self?.present(navController, animated: true)
                    }
                }
            case .failure(let error):
                print("Error fetching user: \(error)")
            }
        }
    }


    // MARK: - Post Loading

    /// Determines the correct data loading strategy based on the current `mode` and fetches posts.
    func loadPosts() {
        // Clear old posts and refresh view
        self.posts = []
        self.collectionView.reloadData()

        switch mode {
        case .feed:
            guard let userID = currentUserID else { return }
            loadFeed(for: userID)
        case .profile(let userID):
            loadUserPosts(for: userID)
        case .userListings(let userID):
            loadUserListings(for: userID)
        case .providedListings(let listings):
            // Display provided listings, sorted by creation date
            self.posts = listings.sorted {
                ($0.created_at) > ($1.created_at)
            }
            collectionView.reloadData()
        case .clubScheduled(clubID: let clubID):
            loadScheduled(for: clubID)
        case .clubListings(clubID: let clubID):
            loadClubListings(for: clubID)
        }
    }


    /// Fetches and displays listing posts associated with a specific club.
    ///
    /// - Parameter clubID: The ID of the club.
    private func loadClubListings(for clubID: String) {
        FirestoreManager.shared.fetchDocumentsWhere(from: Fetch.posts, field: Fetch.club, isEqualTo: clubID, as: Post.self) { result in
            switch result {
            case .success(let posts):
                var finalPosts: [Post] = []
                // Filter for posts that are explicitly listings
                for post in posts {
                    if post.post_type == "listing" {
                        finalPosts.append(post)
                    }
                }

                // Sort listings by date (closest first)
                self.posts = finalPosts.sorted { ($0.date ?? Date.distantFuture) < ($1.date ?? Date.distantFuture) }
                DispatchQueue.main.async { self.collectionView.reloadData()}
            case .failure(let error):
                print("Failed Fetching posts: \(error)")
            }
        }
    }


    /// Fetches and displays scheduled posts (games, practices, etc.) for a specific club.
    ///
    /// - Parameter clubID: The ID of the club.
    private func loadScheduled(for clubID: String) {
        FirestoreManager.shared.fetchDocumentsWhere(from: Fetch.posts, field: Fetch.club, isEqualTo: clubID, as: Post.self) { result in
            switch result {
            case .success(let posts):
                var finalPosts: [Post] = []
                // Filter for posts that are explicitly scheduled events
                for post in posts {
                    if post.post_type == "schedule" {
                        finalPosts.append(post)
                    }
                }

                // Sort scheduled events by date (closest first)
                self.posts = finalPosts.sorted { ($0.date ?? Date.distantFuture) < ($1.date ?? Date.distantFuture) }
                DispatchQueue.main.async { self.collectionView.reloadData()}
            case .failure(let error):
                print("Failed Fetching posts: \(error)")
            }
        }
    }


    /// Loads the main social feed for the current user.
    ///
    /// Fetches post IDs from the user's feed array and retrieves the post data.
    /// - Parameter userID: The ID of the current user.
    private func loadFeed(for userID: String) {
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: userID, as: User.self) { [weak self] result in
            switch result {
            case .success(let user):
                FirestoreManager.shared.fetchDocuments(from: Fetch.posts, withIDs: user.feed ?? [], as: Post.self) { fetchResult in
                    switch fetchResult {
                    case .success(let postData):
                        // Sort by creation date (newest first)
                        self?.posts = postData.sorted {
                            ($0.created_at) > ($1.created_at)
                        }
                        DispatchQueue.main.async { self?.collectionView.reloadData() }
                    case .failure(let error):
                        print("Failed fetching feed posts: \(error)")
                    }
                }
            case .failure(let error):
                print("Failed fetching user feed: \(error)")
            }
        }
    }


    /// Loads all post types associated with a specific user for their profile.
    ///
    /// - Parameter userID: The ID of the profile owner.
    private func loadUserPosts(for userID: String) {
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: userID, as: User.self) { [weak self] result in
            switch result {
            case .success(let user):
                FirestoreManager.shared.fetchDocuments(from: Fetch.posts, withIDs: user.posts ?? [], as: Post.self) { fetchResult in
                    switch fetchResult {
                    case .success(let postData):
                        // Sort posts by creation date (newest first)
                        self?.posts = postData.sorted {
                            ($0.created_at ?? Date.distantPast) > ($1.created_at ?? Date.distantPast)
                        }
                        DispatchQueue.main.async { self?.collectionView.reloadData() }
                    case .failure(let error):
                        print("Failed fetching user posts: \(error)")
                    }
                }
            case .failure(let error):
                print("Failed fetching user posts array: \(error)")
            }
        }
    }


    /// Loads only listing posts associated with a specific user.
    ///
    /// - Parameter userID: The ID of the user.
    private func loadUserListings(for userID: String) {
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: userID, as: User.self) { [weak self] result in
            switch result {
            case .success(let user):
                FirestoreManager.shared.fetchDocuments(from: Fetch.posts, withIDs: user.posts ?? [], as: Post.self) { fetchResult in
                    switch fetchResult {
                    case .success(let postData):
                        // Filter for listings and sort by creation date
                        self?.posts = postData
                            .filter { $0.post_type == "listing" }
                            .sorted {
                                ($0.created_at ?? Date.distantPast) > ($1.created_at ?? Date.distantPast)
                            }
                        DispatchQueue.main.async { self?.collectionView.reloadData() }
                    case .failure(let error):
                        print("Failed fetching user listings: \(error)")
                    }
                }
            case .failure(let error):
                print("Failed fetching user posts array: \(error)")
            }
        }
    }


    // MARK: - Actions

    /// Handles the tap on the chat button, navigating to the list of chats.
    @IBAction func clickedChatButton(_ sender: Any) {
        let chatListVC = ChatsTableViewController()
        navigationController?.pushViewController(chatListVC, animated: true)
    }


    /// Handles the pull-to-refresh gesture, initiating a data reload.
    ///
    /// - Parameter sender: The `UIRefreshControl` that triggered the action.
    @objc private func handleRefresh(_ sender: UIRefreshControl) {
        loadPosts()
        sender.endRefreshing()
    }
}

// MARK: - UICollectionView Delegates & DataSource

extension HomeViewController: UICollectionViewDelegate, UICollectionViewDataSource {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return posts.count
    }


    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let post = posts[indexPath.row]
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: PostCollectionViewCell.identifier, for: indexPath) as? PostCollectionViewCell else {
            fatalError("Unable to dequeue PostCollectionViewCell")
        }
        cell.configure(with: post, delegate: self)
        return cell
    }
}

// MARK: - UICollectionView FlowLayout

extension HomeViewController: UICollectionViewDelegateFlowLayout {

    func collectionView(_ collectionView: UICollectionView,
                        layout collectionViewLayout: UICollectionViewLayout,
                        sizeForItemAt indexPath: IndexPath) -> CGSize {
        let post = posts[indexPath.item]
        let width = collectionView.frame.width - 32
        // Use cached height or a default if the post ID is unavailable
        let height = postHeights[post.id ?? "1"] ?? 400
        return CGSize(width: width, height: height)
    }
}
