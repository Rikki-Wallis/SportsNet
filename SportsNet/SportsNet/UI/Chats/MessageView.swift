//
//  MessageView.swift
//  SportsNet
//
//  Created by Rikki on 22/10/2025.
//

import UIKit

class MessageView: UIView {

    //MARK: - Class Attributes

    private let scrollView = UIScrollView()
    private let messageStack = UIStackView()


    //MARK: - Initialization

    init() {
        super.init(frame: .zero)
        setupViews()
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    //MARK: - View Setup

    /// Configures the scroll view and the vertical stack view for displaying messages, then sets up constraints.
    private func setupViews() {
        // Setup scroll view properties
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsVerticalScrollIndicator = true
        scrollView.alwaysBounceVertical = true
        addSubview(scrollView)

        // Setup message stack properties (vertical alignment, spacing)
        messageStack.axis = .vertical
        messageStack.spacing = 8
        messageStack.alignment = .fill
        messageStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(messageStack)

        // Apply constraints
        NSLayoutConstraint.activate([
            // Scroll view pinned to the edges of the parent view
            scrollView.topAnchor.constraint(equalTo: topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),

            // Message stack pinned to scroll view content area with padding
            messageStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 8),
            messageStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor, constant: 8),
            messageStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor, constant: -8),
            messageStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -8),

            // Ensure the stack view width matches the scroll view's visible width (minus padding)
            messageStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor, constant: -16)
        ])
    }


    //MARK: - Data Management

    /// Clears any existing messages and displays a new set of message bubbles in the view.
    ///
    /// The view will automatically scroll to the bottom after the messages are loaded.
    ///
    /// - Parameter messages: An array of `Message` objects to display.
    func configure(with messages: [Message]) {
        // Remove all current message bubble views from the stack
        messageStack.arrangedSubviews.forEach { view in
            messageStack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }

        // Create and add a new `MessageBubble` for each message
        for message in messages {
            let bubble = MessageBubble(message: message)
            messageStack.addArrangedSubview(bubble)
        }

        // Force layout update to calculate the new content size
        layoutIfNeeded()
    }
}
