import UIKit

//MARK: - Protocols

/// Defines the methods required for a delegate to handle message submission events from the input view.
protocol MessageInputViewDelegate: AnyObject {
    /// Tells the delegate that the send button was tapped and a message should be sent.
    ///
    /// - Parameters:
    ///   - inputView: The `MessageInputView` that triggered the event.
    ///   - message: The non-empty, trimmed text content to be sent.
    func messageInputView(_ inputView: MessageInputView, didSendMessage message: String)
}

//MARK: - Class Implementation

class MessageInputView: UIView {

    //MARK: - Class Attributes

    let textView = UITextView()
    let sendButton = UIButton(type: .system)
    var textViewHeightConstraint: NSLayoutConstraint?

    weak var delegate: MessageInputViewDelegate?


    //MARK: - Initialization

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }


    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }


    //MARK: - Setup Methods

    /// Configures the text view, send button, and establishes the Auto Layout constraints.
    private func setup() {
        backgroundColor = .white

        // Configure the text view for appearance and dynamic height adjustment
        textView.translatesAutoresizingMaskIntoConstraints = false
        textView.isScrollEnabled = false
        textView.font = .systemFont(ofSize: 16)
        textView.textColor = .label
        textView.backgroundColor = .systemGray6
        textView.layer.cornerRadius = 18
        textView.layer.masksToBounds = true
        textView.textContainerInset = UIEdgeInsets(top: 8, left: 12, bottom: 8, right: 12)
        textView.delegate = self

        // Configure the send button appearance and target action
        sendButton.translatesAutoresizingMaskIntoConstraints = false
        sendButton.setImage(UIImage(systemName: "paperplane.fill"), for: .normal)
        sendButton.tintColor = .systemBackground
        sendButton.backgroundColor = .label
        sendButton.layer.cornerRadius = 22
        sendButton.layer.masksToBounds = true
        sendButton.contentMode = .scaleAspectFit
        sendButton.addTarget(self, action: #selector(sendButtonTapped), for: .touchUpInside)

        // Add subviews
        addSubview(textView)
        addSubview(sendButton)

        // Define layout constraints
        textViewHeightConstraint = textView.heightAnchor.constraint(equalToConstant: 44)
        textViewHeightConstraint?.isActive = true

        NSLayoutConstraint.activate([
            // Text view constraints: pinned to the container edges and linked to the send button
            textView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            textView.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            textView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
            textView.trailingAnchor.constraint(equalTo: sendButton.leadingAnchor, constant: -8),

            // Send button constraints: fixed size and vertically centered with the text view
            sendButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            sendButton.centerYAnchor.constraint(equalTo: textView.centerYAnchor),
            sendButton.widthAnchor.constraint(equalToConstant: 44),
            sendButton.heightAnchor.constraint(equalTo: sendButton.widthAnchor),
        ])

        // Initial check to disable the send button if the text view is empty
        updateSendButtonState()
    }


    //MARK: - Actions

    /// Handles the tap event on the send button.
    ///
    /// Trims whitespace, validates the message, notifies the delegate, and clears the input field.
    @objc private func sendButtonTapped() {
        guard let text = textView.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else {
            return
        }

        // Notify delegate with the validated message
        delegate?.messageInputView(self, didSendMessage: text)

        // Clear and reset the text view after sending
        textView.text = ""
        textViewDidChange(textView)
    }


    //MARK: - Helper Methods

    /// Updates the `isEnabled` and `alpha` properties of the send button based on whether the text view contains content.
    private func updateSendButtonState() {
        let hasText = !(textView.text?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
        sendButton.isEnabled = hasText
        sendButton.alpha = hasText ? 1.0 : 0.5
    }


    /// Overrides the intrinsic content size to allow the view's height to automatically adjust based on the text view's content.
    override var intrinsicContentSize: CGSize {
        // Calculate required height for the text content plus vertical padding
        let textViewHeight = textView.sizeThatFits(CGSize(width: textView.frame.width, height: CGFloat.greatestFiniteMagnitude)).height
        let totalHeight = textViewHeight + 16
        return CGSize(width: UIView.noIntrinsicMetric, height: totalHeight)
    }
}

//MARK: - UITextViewDelegate

extension MessageInputView: UITextViewDelegate {

    /// Called when the text within the input view changes.
    ///
    /// It updates the height constraint to accommodate content up to a max height, refreshes the intrinsic content size, and updates the send button state.
    ///
    /// - Parameter textView: The text view whose text has changed.
    func textViewDidChange(_ textView: UITextView) {
        let maxHeight: CGFloat = 100
        let sizeThatFits = textView.sizeThatFits(CGSize(width: textView.frame.width, height: CGFloat.greatestFiniteMagnitude))

        // Update height constraint if content fits within the maximum height
        if sizeThatFits.height <= maxHeight {
            textViewHeightConstraint?.constant = sizeThatFits.height
        }

        // Trigger a layout update based on the new content size
        invalidateIntrinsicContentSize()

        // Ensure the text view content is scrolled to the bottom
        textView.setContentOffset(CGPoint(x: 0, y: textView.contentSize.height - textView.bounds.height), animated: false)

        // Update send button state
        updateSendButtonState()
    }
}
