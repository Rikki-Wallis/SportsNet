//
//  ClubPreviewCell.swift
//  SportsNet
//
//  Created by Rikki on 4/11/2025.
//

import UIKit

class ClubPreviewCell: UITableViewCell {

    // MARK: - Class Attributes

    static let identifier = "ClubPreviewCell"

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


    // MARK: - Setup UI

    /// Configures the appearance and layout constraints for the cell's subviews.
    private func setup() {
        nameLabel.font = .boldSystemFont(ofSize: 16)
        handleLabel.font = .systemFont(ofSize: 14)
        handleLabel.textColor = .darkGray

        // Configure image view appearance
        userPhoto.layer.cornerRadius = 22
        userPhoto.clipsToBounds = true
        userPhoto.contentMode = .scaleAspectFill

        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        handleLabel.translatesAutoresizingMaskIntoConstraints = false
        userPhoto.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(nameLabel)
        contentView.addSubview(handleLabel)
        contentView.addSubview(userPhoto)

        // Set up constraints for subviews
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

    /// Configures the cell with data from a `Club` object, including name, handle, and profile photo.
    ///
    /// - Parameter club: The `Club` model used to populate the cell's content.
    func configure(with club: Club) {
        nameLabel.text = club.name
        handleLabel.text = "@\(club.handle)"

        // Set default placeholder image
        userPhoto.image = UIImage(systemName: "person.circle.fill")
        userPhoto.tintColor = .label

        guard let photoUrl = club.profile_photo_url else { return }

        // Download the club's profile image
        StorageManager.shared.downloadImage(for: photoUrl) { [weak self] result in
            DispatchQueue.main.async {
                guard let self = self else { return }

                switch result {
                case .success(let image):
                    self.userPhoto.image = image
                    self.userPhoto.tintColor = .clear
                case .failure(let error):
                    print("Failed to load club photo: \(error)")
                    // Revert to placeholder on failure
                    self.userPhoto.image = UIImage(systemName: "person.circle.fill")
                    self.userPhoto.tintColor = .label
                }
            }
        }
    }
}
