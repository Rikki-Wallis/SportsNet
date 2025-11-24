import UIKit

class ChatPreviewCell: UITableViewCell {

    //MARK: - Class Attributes

    static let identifier = "ChatPreviewCell"

    private let nameLabel = UILabel()
    private let messageLabel = UILabel()
    private let timeLabel = UILabel()
    private let chatPhoto = UIImageView()


    //MARK: - Initialization

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setup()
    }


    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }


    //MARK: - Setup Methods

    /// Configures the appearance and layout constraints for all subviews within the cell's content view.
    private func setup() {
        // Configure text label appearance
        nameLabel.font = .boldSystemFont(ofSize: 16)
        messageLabel.font = .systemFont(ofSize: 14)
        messageLabel.textColor = .darkGray
        timeLabel.font = .systemFont(ofSize: 12)
        timeLabel.textColor = .gray
        timeLabel.textAlignment = .right

        // Configure chat photo image view properties
        chatPhoto.translatesAutoresizingMaskIntoConstraints = false
        chatPhoto.layer.cornerRadius = 22
        chatPhoto.clipsToBounds = true
        chatPhoto.contentMode = .scaleAspectFill
        chatPhoto.backgroundColor = .secondarySystemBackground

        // Prepare labels for Auto Layout
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        timeLabel.translatesAutoresizingMaskIntoConstraints = false

        // Add subviews to the content view
        contentView.addSubview(nameLabel)
        contentView.addSubview(messageLabel)
        contentView.addSubview(timeLabel)
        contentView.addSubview(chatPhoto)

        // Activate layout constraints
        NSLayoutConstraint.activate([
            // Chat photo constraints (size and leading/top anchor)
            chatPhoto.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            chatPhoto.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            chatPhoto.widthAnchor.constraint(equalToConstant: 44),
            chatPhoto.heightAnchor.constraint(equalToConstant: 44),

            // Name label constraints
            nameLabel.leadingAnchor.constraint(equalTo: chatPhoto.trailingAnchor, constant: 8),
            nameLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),

            // Time label constraints
            timeLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            timeLabel.topAnchor.constraint(equalTo: nameLabel.topAnchor),

            // Message label constraints (fills remaining space)
            messageLabel.leadingAnchor.constraint(equalTo: nameLabel.leadingAnchor),
            messageLabel.topAnchor.constraint(equalTo: nameLabel.bottomAnchor, constant: 4),
            messageLabel.trailingAnchor.constraint(equalTo: timeLabel.trailingAnchor),
            messageLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12)
        ])
    }


    //MARK: - Configuration

    /// Populates the cell's views with data from a specific chat object.
    ///
    /// It updates the name, last message, time, and attempts to load the chat photo.
    ///
    /// - Parameter chat: The `Chat` object used to configure the cell.
    func configure(with chat: Chat) {
        nameLabel.text = chat.name
        messageLabel.text = chat.last_message
        timeLabel.text = formattedTime(chat.timestamp)

        // If no photo URL is available, use a default system image
        guard let photoPath = chat.photo_url else {
            chatPhoto.image = UIImage(systemName: "person.circle.fill")
            chatPhoto.tintColor = .label
            return
        }

        // Download the chat photo asynchronously
        StorageManager.shared.downloadImage(for: photoPath) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let image):
                    self?.chatPhoto.image = image
                case .failure(_):
                    // Use fallback image on download failure
                    self?.chatPhoto.image = UIImage(systemName: "person.circle.fill")
                    self?.chatPhoto.tintColor = .label
                }
            }
        }
    }


    //MARK: - Helper Methods

    /// Formats a `Date` object into a localized time string (e.g., "3:30 PM").
    ///
    /// - Parameter date: The date to format.
    /// - Returns: A string representing the time of the date.
    private func formattedTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
}
