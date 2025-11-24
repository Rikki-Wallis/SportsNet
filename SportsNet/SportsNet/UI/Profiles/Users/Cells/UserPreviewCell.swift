//
//  UserPreviewCell.swift
//  SportsNet
//
//  Created by Rikki on 1/11/2025.
//

import UIKit

class UserPreviewCell: UITableViewCell {

    // MARK: - Class Attributes

    static let identifier = "UserPreviewCell"


    // MARK: - UI Components

    private let nameLabel = UILabel()
    private let handleLabel = UILabel()
    private let userPhoto = UIImageView()


    // MARK: - Initializers

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setup()
    }


    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }


    // MARK: - Setup

    /// Configures and applies constraints to all subviews within the cell.
    private func setup() {
        // Configure text labels
        nameLabel.font = .boldSystemFont(ofSize: 16)
        handleLabel.font = .systemFont(ofSize: 14)
        handleLabel.textColor = .darkGray

        // Configure user photo view
        userPhoto.layer.cornerRadius = 22
        userPhoto.clipsToBounds = true
        userPhoto.contentMode = .scaleAspectFill

        // Prepare views for Auto Layout
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        handleLabel.translatesAutoresizingMaskIntoConstraints = false
        userPhoto.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(nameLabel)
        contentView.addSubview(handleLabel)
        contentView.addSubview(userPhoto)

        // Apply constraints
        NSLayoutConstraint.activate([
            userPhoto.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            userPhoto.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            userPhoto.widthAnchor.constraint(equalToConstant: 44),
            userPhoto.heightAnchor.constraint(equalToConstant: 44),

            nameLabel.leadingAnchor.constraint(equalTo: userPhoto.trailingAnchor, constant: 8),
            nameLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),

            handleLabel.leadingAnchor.constraint(equalTo: nameLabel.leadingAnchor),
            handleLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 4),
            handleLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12)
        ])
    }


    // MARK: - Configuration

    /// Configures the cell's content with user details and asynchronously loads the profile photo.
    ///
    /// - Parameter user: The `User` object containing the data to display.
    func configure(with user: User) {
        // Set basic user info
        nameLabel.text = user.username
        handleLabel.text = "@\(user.handle)"

        // Set default placeholder image
        userPhoto.image = UIImage(systemName: "person.circle.fill")
        userPhoto.tintColor = .label

        guard let photoUrl = user.profile_photo_url else { return }

        // Download the profile photo asynchronously
        StorageManager.shared.downloadImage(for: photoUrl) { [weak self] result in
            DispatchQueue.main.async {
                guard let self = self else { return }

                switch result {
                case .success(let image):
                    self.userPhoto.image = image
                    self.userPhoto.tintColor = .clear
                case .failure(let error):
                    print("Failed to load user photo:", error)
                    self.userPhoto.image = UIImage(systemName: "person.circle.fill")
                    self.userPhoto.tintColor = .label
                }
            }
        }
    }
}
