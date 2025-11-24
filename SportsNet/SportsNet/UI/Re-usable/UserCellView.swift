//
//  UserCellView.swift
//  SportsNet
//
//  Created by Rikki on 22/10/2025.
//

import UIKit
import Foundation

/// A reusable view component that displays a user's profile picture and username or handle.
class UserCellView: UIView {

    // MARK: - UI Components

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


    // MARK: - UI Setup

    /// Configures the layout, constraints, and initial appearance of the subviews.
    private func setupUI() {
        addSubview(imageView)
        addSubview(usernameLabel)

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
            imageView.topAnchor.constraint(equalTo: topAnchor, constant: 6),
            imageView.centerXAnchor.constraint(equalTo: centerXAnchor),
            imageView.widthAnchor.constraint(equalToConstant: 44),
            imageView.heightAnchor.constraint(equalToConstant: 44),

            usernameLabel.topAnchor.constraint(equalTo: imageView.bottomAnchor, constant: 4),
            usernameLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
            usernameLabel.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor)
        ])
    }


    // MARK: - Configuration

    /// Populates the view with data from a `User` object, fetching the profile image asynchronously.
    ///
    /// - Parameters:
    ///   - user: The `User` object containing the data to display.
    ///   - displayHandle: If `true`, the user's handle is shown; otherwise, the username is shown.
    ///   - handleColor: The color of the username/handle label.
    func configure(with user: User, displayHandle: Bool, handleColor: UIColor = .label) {
        // Set label text based on display preference and apply color
        usernameLabel.text = displayHandle ? user.handle : user.username
        usernameLabel.textColor = handleColor
        
        // Set placeholder image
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
                    print("Failed to load user profile image:", error)
                    self.imageView.image = UIImage(named: "defaultProfile")
                }
            }
        }
    }
}
