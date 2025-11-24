//
//  PlayerCell.swift
//  SportsNet
//
//  Created by Rikki on 9/10/2025.
//

import UIKit
import Foundation

/// A collection view cell used to display a user's profile picture and username/handle.
class UserCell: UICollectionViewCell {

    // MARK: - Class Attributes

    static let reuseIdentifier = "PlayerCell"

    // UI Components
    private let imageView = UIImageView()
    private let usernameLabel = UILabel()


    // MARK: - Initializers

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }


    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }


    // MARK: - Setup UI

    /// Configures the layout and appearance of the image view and label within the cell.
    private func setupUI() {
        contentView.addSubview(imageView)
        contentView.addSubview(usernameLabel)

        imageView.translatesAutoresizingMaskIntoConstraints = false
        usernameLabel.translatesAutoresizingMaskIntoConstraints = false

        // Configure image view appearance
        imageView.layer.cornerRadius = 20
        imageView.clipsToBounds = true
        imageView.contentMode = .scaleAspectFill

        // Configure label appearance
        usernameLabel.font = .systemFont(ofSize: 12)
        usernameLabel.textAlignment = .center

        // Set constraints
        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            imageView.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            imageView.widthAnchor.constraint(equalToConstant: 44),
            imageView.heightAnchor.constraint(equalToConstant: 44),

            usernameLabel.topAnchor.constraint(equalTo: imageView.bottomAnchor, constant: 4),
            usernameLabel.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            usernameLabel.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor)
        ])
    }


    // MARK: - Configuration

    /// Configures the cell with user data, optionally displaying the handle instead of the username.
    ///
    /// - Parameters:
    ///   - user: The `User` object providing the data.
    ///   - displayHandle: A boolean indicating whether to show the user's handle (`true`) or username (`false`).
    ///   - handleColor: The color to apply to the username/handle label.
    func configure(with user: User, displayHandle: Bool, handleColor: UIColor = .label) {
        // Set label text based on display preference and apply color
        usernameLabel.text = displayHandle ? user.handle : user.username
        usernameLabel.textColor = handleColor

        // Set placeholder while loading
        imageView.image = UIImage(named: "defaultProfile")

        guard let urlString = user.profile_photo_url else { return }

        // Download the profile image
        StorageManager.shared.downloadImage(for: urlString) { [weak self] result in
            DispatchQueue.main.async {
                guard let self = self else { return }

                switch result {
                case .success(let image):
                    self.imageView.image = image
                case .failure(let error):
                    print("Failed to load profile image:", error)
                    self.imageView.image = UIImage(named: "defaultProfile")
                }
            }
        }
    }
}
