import UIKit

class CommentTableCell: UITableViewCell {

    // MARK: - Class Attributes

    static let identifier = "CommentTableCell"

    private let profileImageView = UIImageView()
    private let usernameLabel = UILabel()
    private let profileStack = UIStackView()
    private let commentTextBubble = UIView()
    private let commentLabel = UILabel()


    // MARK: - Initialisation

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupViews()
    }


    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupViews()
    }


    // MARK: - Setup Methods

    /// Configures the layout, appearance, and constraints for all subviews within the cell.
    private func setupViews() {
        // Configure the vertical stack view for the profile image and username
        profileStack.axis = .vertical
        profileStack.alignment = .center
        profileStack.spacing = 4
        profileStack.translatesAutoresizingMaskIntoConstraints = false

        // Configure profile image view appearance and size constraints
        profileImageView.translatesAutoresizingMaskIntoConstraints = false
        profileImageView.layer.cornerRadius = 22
        profileImageView.clipsToBounds = true
        profileImageView.contentMode = .scaleAspectFill
        profileImageView.widthAnchor.constraint(equalToConstant: 44).isActive = true
        profileImageView.heightAnchor.constraint(equalToConstant: 44).isActive = true

        // Configure username label appearance
        usernameLabel.font = .systemFont(ofSize: 12)
        usernameLabel.textAlignment = .center
        usernameLabel.numberOfLines = 1
        usernameLabel.setContentHuggingPriority(.required, for: .horizontal)
        usernameLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        // Add views to the stack and content view
        profileStack.addArrangedSubview(profileImageView)
        profileStack.addArrangedSubview(usernameLabel)

        contentView.addSubview(profileStack)
        contentView.addSubview(commentTextBubble)
        commentTextBubble.addSubview(commentLabel)

        profileStack.translatesAutoresizingMaskIntoConstraints = false
        commentTextBubble.translatesAutoresizingMaskIntoConstraints = false
        commentLabel.translatesAutoresizingMaskIntoConstraints = false

        // Configure comment bubble appearance
        commentTextBubble.layer.cornerRadius = 12
        commentTextBubble.clipsToBounds = true
        commentTextBubble.backgroundColor = .label

        // Configure comment text label appearance
        commentLabel.numberOfLines = 0
        commentLabel.font = UIFont.systemFont(ofSize: 14)
        commentLabel.textColor = .systemBackground

        // Activate layout constraints
        NSLayoutConstraint.activate([
            // Profile stack constraints
            profileStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            profileStack.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            profileStack.widthAnchor.constraint(lessThanOrEqualToConstant: 80),
            profileStack.topAnchor.constraint(greaterThanOrEqualTo: contentView.topAnchor, constant: 8),
            profileStack.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -8),

            // Comment bubble constraints
            commentTextBubble.leadingAnchor.constraint(equalTo: profileStack.trailingAnchor, constant: 12),
            commentTextBubble.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            commentTextBubble.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            commentTextBubble.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -8),

            // Comment label constraints inside bubble
            commentLabel.leadingAnchor.constraint(equalTo: commentTextBubble.leadingAnchor, constant: 12),
            commentLabel.trailingAnchor.constraint(equalTo: commentTextBubble.trailingAnchor, constant: -12),
            commentLabel.topAnchor.constraint(equalTo: commentTextBubble.topAnchor, constant: 8),
            commentLabel.bottomAnchor.constraint(equalTo: commentTextBubble.bottomAnchor, constant: -8),

            // Minimum cell height constraint
            contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: 80)
        ])
    }


    // MARK: - Configuration

    /// Configures the cell with comment data and the corresponding user details.
    ///
    /// - Parameters:
    ///   - comment: The `Comment` data model.
    ///   - user: The `User` who posted the comment.
    ///   - displayHandle: If `true`, displays the user's handle; otherwise, displays the username.
    func configure(with comment: Comment, user: User, displayHandle: Bool = false) {
        // Set username/handle text and color
        if displayHandle {
            usernameLabel.text = "@\(user.handle ?? "")"
            usernameLabel.textColor = .systemGray
        } else {
            usernameLabel.text = user.username
            usernameLabel.textColor = .label
        }

        commentLabel.text = comment.text

        // Default to a placeholder image
        profileImageView.image = UIImage(named: "defaultProfile")

        // Asynchronously load the user's profile image if a URL exists
        if let urlString = user.profile_photo_url {
            StorageManager.shared.downloadImage(for: urlString) { [weak self] result in
                DispatchQueue.main.async {
                    switch result {
                    case .success(let image):
                        self?.profileImageView.image = image
                    case .failure:
                        self?.profileImageView.image = UIImage(named: "defaultProfile")
                    }
                }
            }
        }
    }
}
