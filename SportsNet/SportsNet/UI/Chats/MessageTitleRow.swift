import UIKit

class MessageTitleRowView: UIView {

    // MARK: - Class Attributes

    private let imageView = UIImageView()
    private let nameLabel = UILabel()


    // MARK: - Initialization

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupViews()
        setupLayout()
    }


    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupViews()
        setupLayout()
    }


    // MARK: - View Setup

    /// Configures the appearance properties for the image view and name label.
    private func setupViews() {
        // Configure image view properties
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.layer.cornerRadius = 25
        imageView.clipsToBounds = true
        imageView.contentMode = .scaleAspectFill
        imageView.backgroundColor = .secondarySystemBackground

        // Configure name label properties
        nameLabel.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        nameLabel.translatesAutoresizingMaskIntoConstraints = false

        // Add subviews
        addSubview(imageView)
        addSubview(nameLabel)
    }


    /// Establishes the Auto Layout constraints for positioning the subviews.
    private func setupLayout() {
        NSLayoutConstraint.activate([
            // Image view constraints: pinned vertically and fixed size
            imageView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            imageView.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            imageView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10),
            imageView.widthAnchor.constraint(equalToConstant: 50),
            imageView.heightAnchor.constraint(equalToConstant: 50),

            // Name label constraints: positioned next to the image view
            nameLabel.leadingAnchor.constraint(equalTo: imageView.trailingAnchor, constant: 20),
            nameLabel.topAnchor.constraint(equalTo: imageView.topAnchor),
            nameLabel.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
        ])
    }


    // MARK: - Configuration

    /// Configures the view with the chat's name and photo URL.
    ///
    /// It updates the name label and attempts to asynchronously download and set the chat's photo.
    ///
    /// - Parameters:
    ///   - chatPhotoURL: The URL string for the chat's profile photo.
    ///   - chatName: The display name of the chat or participant.
    func configure(chatPhotoURL: String?, chatName: String) {
        nameLabel.text = chatName

        // If no photo URL is provided, use a default system image
        guard let photoPath = chatPhotoURL else {
            imageView.image = UIImage(systemName: "person.circle.fill")
            imageView.tintColor = .label
            return
        }

        // Asynchronously download the image
        StorageManager.shared.downloadImage(for: photoPath) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let image):
                    self?.imageView.image = image
                case .failure(_):
                    // Use a fallback system image on download failure
                    self?.imageView.image = UIImage(systemName: "person.circle.fill")
                    self?.imageView.tintColor = .label
                }
            }
        }
    }
}
