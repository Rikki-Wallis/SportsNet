//
//  ChatViewController.swift
//  SportsNet
//
//  Created by Rikki on 22/10/2025.
//

import UIKit
import FirebaseAuth
import FirebaseFirestore

class ChatViewController: UIViewController {

    //MARK: - Class Attributes

    private let chat: Chat

    private let topBar = MessageTitleRowView()
    private let middleBar = MessageView()
    private let bottomBar = MessageInputView()

    private var stackView: UIStackView!
    private var messages: [Message] = []
    private var messageListener: ListenerRegistration?


    //MARK: - Initialization

    /// Initializes the chat view controller with a specific chat object.
    ///
    /// - Parameter chat: The `Chat` object containing details for the current conversation.
    init(chat: Chat) {
        self.chat = chat
        super.init(nibName: nil, bundle: nil)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    //MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        setupViews()
        setupMessageListener()

        // Set the delegate for handling message input events
        bottomBar.delegate = self

        // Add a gesture recognizer to dismiss the keyboard when tapping outside the input field
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
    }


    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)

        // Remove the listener when the view is about to disappear
        messageListener?.remove()
    }


    //MARK: - Setup Methods

    /// Configures and arranges the subviews (top bar, message view, and input bar) using Auto Layout.
    private func setupViews() {
        // Configure and prepare subviews for Auto Layout
        topBar.configure(chatPhotoURL: chat.photo_url, chatName: chat.name)
        topBar.translatesAutoresizingMaskIntoConstraints = false

        middleBar.translatesAutoresizingMaskIntoConstraints = false

        bottomBar.translatesAutoresizingMaskIntoConstraints = false

        // Create a vertical stack view to arrange the top and middle bars
        stackView = UIStackView(arrangedSubviews: [topBar, middleBar])
        stackView.axis = .vertical
        stackView.spacing = 12
        stackView.translatesAutoresizingMaskIntoConstraints = false

        // Add subviews to the main view
        view.addSubview(stackView)
        view.addSubview(bottomBar)

        // Activate constraints for proper layout
        NSLayoutConstraint.activate([
            // Bottom bar constraints anchored to the keyboard layout guide
            bottomBar.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            bottomBar.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            bottomBar.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor, constant: -12),

            // Stack view constraints
            stackView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            stackView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stackView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            stackView.bottomAnchor.constraint(equalTo: bottomBar.topAnchor, constant: -12),
        ])
    }


    /// Establishes a real-time Firestore listener for messages in the current chat.
    /// Updates the `middleBar` with new messages and scrolls to the bottom upon receipt.
    private func setupMessageListener() {
        guard let chatID = chat.id else {
            print("Chat ID is nil")
            return
        }

        // Use FirestoreManager to listen for real-time updates to the messages collection
        messageListener = FirestoreManager.shared.listenToMessages(for: chatID) { [weak self] result in
            guard let self = self else { return }

            switch result {
            case .success(let messages):
                DispatchQueue.main.async {
                    self.messages = messages
                    self.middleBar.configure(with: self.messages)
                    self.middleBar.scrollToBottom()
                }
            case .failure(let error):
                print("Error listening for messages: \(error)")
            }
        }
    }


    //MARK: - Message Handling

    /// Creates and attempts to send a new message to the Firestore database.
    ///
    /// - Parameter messageText: The text content of the message to be sent.
    private func sendMessage(_ messageText: String) {
        // Ensure required IDs are available before proceeding
        guard let chatID = chat.id,
              let currentUserID = Auth.auth().currentUser?.uid else {
            print("Cannot send message - chatID: \(chat.id ?? "nil"), userID: \(Auth.auth().currentUser?.uid ?? "nil")")
            return
        }

        // Construct the Message object
        let message = Message(
            id: nil,
            sender_id: currentUserID,
            text: messageText,
            timestamp: Date(),
            recieved: false
        )

        do {
            // Encode the message object for Firestore
            let messageData = try Firestore.Encoder().encode(message)

            // Add the document to the 'messages' subcollection
            Firestore.firestore()
                .collection(Fetch.chats)
                .document(chatID)
                .collection("messages")
                .addDocument(data: messageData) { [weak self] error in
                    if let error = error {
                        print("Failed to send message: \(error)")
                        DispatchQueue.main.async {
                            self?.showErrorAlert(message: "Failed to send message. Please try again.")
                        }
                        return
                    }

                    // On success, update the parent chat document
                    self?.updateChatLastMessage(chatID: chatID, lastMessage: messageText)
                }
        } catch {
            print("Failed to encode message: \(error)")
            showErrorAlert(message: "Failed to encode message.")
        }
    }


    /// Updates the `last_message` and `timestamp` fields of the chat document in Firestore.
    ///
    /// - Parameters:
    ///   - chatID: The ID of the chat document to update.
    ///   - lastMessage: The text of the most recently sent message.
    private func updateChatLastMessage(chatID: String, lastMessage: String) {
        FirestoreManager.shared.updateFields(
            in: Fetch.chats,
            documentID: chatID,
            fields: [
                "last_message": lastMessage,
                "timestamp": FieldValue.serverTimestamp()
            ]
        ) { error in
            if let error = error {
                print("Failed to update chat last_message: \(error)")
            }
        }
    }


    //MARK: - Helper Methods

    /// Dismisses the keyboard by ending editing on the view.
    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }


    /// Presents a standard UIAlertController to display an error message.
    ///
    /// - Parameter message: The localized error description to display.
    private func showErrorAlert(message: String) {
        let alert = UIAlertController(title: "Error", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}


//MARK: - MessageInputViewDelegate

extension ChatViewController: MessageInputViewDelegate {

    /// Delegate method called when the user sends a message via the input view.
    ///
    /// - Parameters:
    ///   - inputView: The `MessageInputView` instance that triggered the event.
    ///   - message: The text content of the message to be sent.
    func messageInputView(_ inputView: MessageInputView, didSendMessage message: String) {
        sendMessage(message)
    }
}


//MARK: - MessageView Extension for Scrolling

extension MessageView {
    /// Scrolls the message view content to the bottom, typically to display the latest message.
    func scrollToBottom() {
        // TODO:
        return
    }
}
