//
//  ListingNotificationCell.swift
//  SportsNet
//
//  Created by Rikki on 8/11/2025.
//

import UIKit

class ListingNotificationCell: UITableViewCell {

    // MARK: - Class Attributes

    static let identifier = "ListingNotificationCell"

    private let profileImageView = UIImageView()
    private let handleLabel = UILabel()
    private let statusLabel = UILabel()
    private let titleLabel = UILabel()
    private let chevronImageView = UIImageView(image: UIImage(systemName: "chevron.right"))


    // MARK: - Initialization

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Setup UI

    /// Configures the visual appearance of the cell and lays out its subviews.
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

        // Configure text labels
        handleLabel.font = .systemFont(ofSize: 14, weight: .medium)
        statusLabel.font = .systemFont(ofSize: 12, weight: .regular)
        statusLabel.textColor = .secondaryLabel
        titleLabel.font = .systemFont(ofSize: 14)
        titleLabel.textColor = .label

        // Stack view to manage the text hierarchy
        let textStack = UIStackView(arrangedSubviews: [handleLabel, statusLabel, titleLabel])
        textStack.axis = .vertical
        textStack.spacing = 2

        // Prepare all elements for Auto Layout
        textStack.translatesAutoresizingMaskIntoConstraints = false
        profileImageView.translatesAutoresizingMaskIntoConstraints = false
        handleLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        chevronImageView.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(profileImageView)
        contentView.addSubview(textStack)
        contentView.addSubview(chevronImageView)

        // Apply constraints
        NSLayoutConstraint.activate([
            // Profile Image
            profileImageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            profileImageView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            profileImageView.widthAnchor.constraint(equalToConstant: 50),
            profileImageView.heightAnchor.constraint(equalToConstant: 50),

            // Chevron (Right Arrow)
            chevronImageView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),
            chevronImageView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            chevronImageView.widthAnchor.constraint(equalToConstant: 12),
            chevronImageView.heightAnchor.constraint(equalToConstant: 20),

            // Text Stack
            textStack.leadingAnchor.constraint(equalTo: profileImageView.trailingAnchor, constant: 12),
            textStack.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            textStack.trailingAnchor.constraint(equalTo: chevronImageView.leadingAnchor, constant: -8)
        ])

    }


    // MARK: - Configuration

    /// Configures the cell content using data from a listing notification, the related user, and the listing post.
    ///
    /// - Parameters:
    ///   - notification: The `ListingNotification` object.
    ///   - user: The `User` who accepted the listing.
    ///   - listing: The `Post` that was accepted.
    func configureWithListingNotification(_ notification: ListingNotification, user: User, listing: Post) {
        handleLabel.text = user.handle
        statusLabel.text = "Accepted Listing"
        titleLabel.text = listing.title ?? "Untitled Listing"

        // Download and set the user's profile image
        if let path = user.profile_photo_url {
            StorageManager.shared.downloadImage(for: path) { [weak self] result in
                switch result {
                case .success(let image):
                    self?.profileImageView.image = image
                case .failure(_):
                    self?.profileImageView.image = UIImage(systemName: "person.circle.fill")
                }
            }
        } else {
            // Set default image if no URL is available
            profileImageView.image = UIImage(systemName: "person.circle.fill")
        }
    }
}
