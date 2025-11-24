import FirebaseAuth
import Foundation
import UIKit

// MARK: - Delegate

/// Protocol for handling interactions within the PostCardView.
protocol PostCardViewDelegate: AnyObject {

    /// Notifies the delegate when the 'View Post' button is tapped.
    /// - Parameter post: The post associated with the card.
    func didTapViewPost(for post: Post)


    /// Notifies the delegate when the 'Like' button is tapped.
    /// - Parameter post: The post associated with the card.
    func didTapLike(post: Post)


    /// Notifies the delegate when the 'Comment' button is tapped.
    /// - Parameter post: The post associated with the card.
    func didTapComment(post: Post)
}

class PostCardView: UIView {

    // MARK: - Class Attributes

    weak var delegate: PostCardViewDelegate?
    var post: Post

    let profileImageView = UIImageView()
    let usernameLabel = UILabel()
    let viewPostButton = UIButton(type: .system)

    let captionLabel = UILabel()
    let contentContainer = UIView()
    let likeButton = UIButton(type: .system)
    let likeCountLabel = UILabel()
    let commentButton = UIButton(type: .system)

    private var mainStack: UIStackView?


    // MARK: - Initialisation

    init(post: Post) {
        self.post = post
        super.init(frame: .zero)
        print("Initializing PostCardView with post: \(post.id ?? "Unknown ID")")
        setupView()
        layoutView()
        configureWithPost(post)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Setup

    private func setupView() {
        print("Setting up views...")
        backgroundColor = .label
        layer.cornerRadius = 12
        clipsToBounds = true

        profileImageView.contentMode = .scaleAspectFill
        profileImageView.layer.cornerRadius = 20
        profileImageView.clipsToBounds = true
        profileImageView.translatesAutoresizingMaskIntoConstraints = false
        profileImageView.widthAnchor.constraint(equalToConstant: 44).isActive = true
        profileImageView.heightAnchor.constraint(equalToConstant: 44).isActive = true

        usernameLabel.font = UIFont.boldSystemFont(ofSize: 16)
        usernameLabel.textColor = .systemBackground

        viewPostButton.setTitle("View", for: .normal)
        viewPostButton.addTarget(self, action: #selector(viewPostTapped), for: .touchUpInside)
        viewPostButton.tintColor = .systemBackground

        likeButton.setImage(UIImage(systemName: "heart"), for: .normal)
        likeButton.tintColor = .systemBackground
        likeButton.addTarget(self, action: #selector(likeTapped), for: .touchUpInside)

        likeCountLabel.font = UIFont.systemFont(ofSize: 14)
        likeCountLabel.textColor = .systemBackground
        likeCountLabel.textAlignment = .center

        commentButton.setImage(UIImage(systemName: "bubble.right"), for: .normal)
        commentButton.tintColor = .systemBackground
        commentButton.addTarget(self, action: #selector(commentTapped), for: .touchUpInside)

        captionLabel.numberOfLines = 0
        captionLabel.font = UIFont.systemFont(ofSize: 14)
        captionLabel.textColor = .systemBackground
    }


    private func layoutView() {
        print("Laying out the view...")
        let topBar = UIStackView(arrangedSubviews: [profileImageView, usernameLabel, UIView(), viewPostButton])
        topBar.axis = .horizontal
        topBar.alignment = .center
        topBar.spacing = 8

        contentContainer.translatesAutoresizingMaskIntoConstraints = false

        // Configure the bottom bar which contains the like and comment actions
        let bottomBar = configureBottomBar()
        let stack = UIStackView(arrangedSubviews: [
            topBar,
            makeDivider(),
            contentContainer,
            makeDivider(),
            bottomBar,
            makeDivider(),
            captionLabel
        ])
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false

        addSubview(stack)
        mainStack = stack

        NSLayoutConstraint.activate([
            topBar.heightAnchor.constraint(equalToConstant: 44),
            bottomBar.heightAnchor.constraint(equalToConstant: 44),

            stack.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -12)
        ])
    }


    // MARK: - Post Configuration

    /// Updates the view with new post data by tearing down and rebuilding the structure.
    /// - Parameter post: The new `Post` object to display.
    func reconfigure(_ post: Post) {
        print("Reconfiguring PostCardView with new post: \(post.id ?? "Unknown ID")")
        self.post = post

        // Remove old views and constraints to ensure a fresh layout
        if let oldStack = mainStack {
            oldStack.removeFromSuperview()
            mainStack = nil
        }

        // Clear content container before configuring new content
        contentContainer.subviews.forEach { $0.removeFromSuperview() }

        // Rebuild the view with the new post data
        setupView()
        layoutView()
        configureWithPost(post)
    }


    /// Configures the card's header, profile image, and caption using data fetched asynchronously from Firestore.
    /// - Parameter post: The `Post` data object to configure the view with.
    func configureWithPost(_ post: Post) {
        print("Configuring with post ID: \(post.id ?? "Unknown ID")")
        self.post = post

        let postCreator = post.user_id
        var fetchedUser: User?
        let group = DispatchGroup()

        group.enter()
        // Fetch the user data for the post creator
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: postCreator, as: User.self) { userData in
            switch userData {
            case .success(let userData):
                fetchedUser = userData
                print("Fetched user data successfully for user: \(userData.username)")
            case .failure(let error):
                print("Could not find User Data in PostCard: \(error)")
            }
            group.leave()
        }

        // Once user data is fetched, update the UI on the main thread
        group.notify(queue: .main) {
            guard let username = fetchedUser?.username else {
                print("Failed to fetch username.")
                return
            }
            self.usernameLabel.text = username
            self.captionLabel.text = "\(username): \(post.caption ?? "")"
            print("Updated username and caption for post: \(username)")

            // Download and set the profile image
            guard let urlString = fetchedUser?.profile_photo_url else {
                self.profileImageView.image = UIImage(systemName: "person.circle.fill")
                print("No profile photo found for user, using default image.")
                return
            }

            StorageManager.shared.downloadImage(for: urlString) { [weak self] result in
                DispatchQueue.main.async {
                    guard let self = self else { return }

                    switch result {
                    case .success(let image):
                        self.profileImageView.image = image
                        print("Successfully downloaded and set profile image.")
                    case .failure(let error):
                        print("Failed to load image from StorageManager: \(error)")
                        self.profileImageView.image = UIImage(systemName: "person.circle.fill")
                        self.profileImageView.tintColor = .label
                    }
                }
            }

            // Update the like button state and count
            self.updateLikeButton()
        }
    }


    /// Creates a thin horizontal line divider.
    ///
    /// - Parameters:
    ///   - height: The height of the divider. Defaults to 1.
    ///   - color: The color of the divider. Defaults to `.separator`.
    /// - Returns: A configured `UIView` used as a divider.
    private func makeDivider(height: CGFloat = 1, color: UIColor = .separator) -> UIView {
        let divider = UIView()
        divider.backgroundColor = color
        divider.heightAnchor.constraint(equalToConstant: height).isActive = true
        return divider
    }


    /// Configures and returns the view for the bottom action bar (like/comment).
    ///
    /// - Returns: A `UIView` configured with the bottom bar actions.
    func configureBottomBar() -> UIView {
        print("Configuring bottom bar...")
        let bottomBar = UIStackView(arrangedSubviews: [likeButton, likeCountLabel, commentButton])
        bottomBar.axis = .horizontal
        bottomBar.spacing = 8
        bottomBar.alignment = .center
        bottomBar.distribution = .fillProportionally
        bottomBar.heightAnchor.constraint(equalToConstant: 30).isActive = true
        return bottomBar
    }


    // MARK: - Actions

    @objc private func viewPostTapped() {
        print("View post button tapped for post: \(post.id ?? "Unknown ID")")
        delegate?.didTapViewPost(for: post)
    }


    @objc private func likeTapped() {
        guard let currentUser = Auth.auth().currentUser else {
            print("No current user found for liking the post.")
            return
        }
        guard var likeIDs = post.like_ids else {
            print("No like IDs found for post.")
            return
        }

        // Check if the current user has already liked the post
        if likeIDs.contains(currentUser.uid) {
            // User is unliking the post
            likeIDs.remove(at: likeIDs.firstIndex(of: currentUser.uid)!)
            post.like_ids = likeIDs
            // Remove user ID from the 'like_ids' array in Firestore
            FirestoreManager.shared.removeFromArray(in: Fetch.posts, documentID: post.id ?? " ", field: "like_ids", value: currentUser.uid)
            print("User \(currentUser.uid) unliked the post.")
        } else {
            // User is liking the post
            post.like_ids?.append(currentUser.uid)
            // Add user ID to the 'like_ids' array in Firestore
            FirestoreManager.shared.appendToArray(in: Fetch.posts, documentID: post.id ?? " ", field: "like_ids", value: currentUser.uid)
            print("User \(currentUser.uid) liked the post.")
        }

        // Update the visual state of the like button and count
        updateLikeButton()
    }


    @objc private func commentTapped() {
        print("Comment button tapped for post: \(post.id ?? "Unknown ID")")
        delegate?.didTapComment(post: post)
    }


    // MARK: - Helper Methods

    /// Updates the appearance of the like button and the like count label based on the current user's like status.
    func updateLikeButton() {
        // Check for current user ID to determine like status
        guard let currentUser = Auth.auth().currentUser else {
            print("No current user found to update like button.")
            return
        }
        let isLiked = post.like_ids?.contains(currentUser.uid) ?? false

        // Change button icon to filled or outline heart
        let heartImage = isLiked ? UIImage(systemName: "heart.fill") : UIImage(systemName: "heart")
        likeButton.setImage(heartImage, for: .normal)

        // Update the displayed like count
        let likeCount = post.like_ids?.count ?? 0
        likeCountLabel.text = "\(likeCount)"
        print("Updated like button for post: \(post.id ?? "Unknown ID"). Like count: \(likeCount)")
    }
}
