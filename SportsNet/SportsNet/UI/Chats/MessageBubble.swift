import UIKit

class MessageBubble: UIView {

    //MARK: - Class Attributes

    private let message: Message
    private let textLabel = UILabel()
    private let timestampLabel = UILabel()
    private let bubbleView = UIView()
    private var showTimestamp = false


    //MARK: - Initialization

    /// Initializes the message bubble with the message content and sender status.
    ///
    /// - Parameter message: The `Message` object containing the text and timestamp.
    init(message: Message) {
        self.message = message
        super.init(frame: .zero)
        configureView()
        setupTapGesture()
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    //MARK: - Setup Methods

    /// Configures the appearance, content, and Auto Layout constraints for the bubble and text components.
    private func configureView() {
        // Configure text label content and appearance
        textLabel.text = message.text
        textLabel.numberOfLines = 0
        textLabel.textColor = .systemBackground

        // Configure bubble appearance based on sender status
        bubbleView.backgroundColor = message.recieved ? .label : .blue
        bubbleView.layer.cornerRadius = 15
        bubbleView.layer.masksToBounds = true

        // Prepare views for Auto Layout
        bubbleView.translatesAutoresizingMaskIntoConstraints = false
        textLabel.translatesAutoresizingMaskIntoConstraints = false

        // Add subviews
        bubbleView.addSubview(textLabel)
        addSubview(bubbleView)
        addSubview(timestampLabel)

        // Text constraints inside the bubble view
        NSLayoutConstraint.activate([
            textLabel.topAnchor.constraint(equalTo: bubbleView.topAnchor, constant: 10),
            textLabel.bottomAnchor.constraint(equalTo: bubbleView.bottomAnchor, constant: -10),
            textLabel.leadingAnchor.constraint(equalTo: bubbleView.leadingAnchor, constant: 15),
            textLabel.trailingAnchor.constraint(equalTo: bubbleView.trailingAnchor, constant: -15)
        ])

        // Determine bubble horizontal alignment based on `recieved` status
        let alignment: NSLayoutConstraint
        if message.recieved {
            alignment = bubbleView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20)
        } else {
            alignment = bubbleView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20)
        }

        // Apply bubble size and vertical constraints
        NSLayoutConstraint.activate([
            alignment,
            bubbleView.topAnchor.constraint(equalTo: topAnchor),
            bubbleView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -20),
            bubbleView.widthAnchor.constraint(lessThanOrEqualToConstant: 300)
        ])

        // Configure timestamp label appearance and initial state
        timestampLabel.font = UIFont.systemFont(ofSize: 10)
        timestampLabel.textColor = .gray
        timestampLabel.text = formattedTimestamp()
        timestampLabel.isHidden = true
        timestampLabel.translatesAutoresizingMaskIntoConstraints = false

        // Timestamp constraints anchored below the bubble and aligned with the bubble's edge
        NSLayoutConstraint.activate([
            timestampLabel.topAnchor.constraint(equalTo: bubbleView.bottomAnchor, constant: 2),
            message.recieved ?
                timestampLabel.leadingAnchor.constraint(equalTo: bubbleView.leadingAnchor, constant: 10) :
                timestampLabel.trailingAnchor.constraint(equalTo: bubbleView.trailingAnchor, constant: -10)
        ])
    }


    /// Sets up a tap gesture recognizer on the view to toggle the timestamp visibility.
    private func setupTapGesture() {
        let tap = UITapGestureRecognizer(target: self, action: #selector(toggleTimestamp))
        self.addGestureRecognizer(tap)
    }


    //MARK: - Actions

    /// Toggles the visibility of the timestamp label when the bubble is tapped.
    @objc private func toggleTimestamp() {
        showTimestamp.toggle()
        timestampLabel.isHidden = !showTimestamp
    }


    //MARK: - Helper Methods

    /// Formats the message's timestamp into a concise hour string (e.g., "3 PM").
    ///
    /// - Returns: A string representing the formatted time.
    private func formattedTimestamp() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h a"
        return formatter.string(from: message.timestamp)
    }
}
