//
//  CommentViewController.swift
//  SportsNet
//
//  Created by Rikki on 7/11/2025.
//

import UIKit
import FirebaseAuth

class CommentViewController: UIViewController {

    // MARK: - Class Attributes

    var post: Post
    private let captionLabel = UILabel()
    private var commentTableView: CommentTableView!
    private let messageInputView = MessageInputView()


    // MARK: - Initializer

    init(post: Post) {
        self.post = post
        super.init(nibName: nil, bundle: nil)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        // Configure all child views
        setupCaptionLabel()
        setupCommentTableView()
        setupMessageInputView()

        // Add views to the controller's view hierarchy
        view.addSubview(captionLabel)
        view.addSubview(commentTableView)
        view.addSubview(messageInputView)

        // Set up layout constraints
        NSLayoutConstraint.activate([
            // Caption label constraints
            captionLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            captionLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            captionLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            // Comment table view constraints
            commentTableView.topAnchor.constraint(equalTo: captionLabel.bottomAnchor, constant: 12),
            commentTableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            commentTableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            commentTableView.bottomAnchor.constraint(equalTo: messageInputView.topAnchor),

            // Message input view constraints
            messageInputView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            messageInputView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            messageInputView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            messageInputView.heightAnchor.constraint(equalToConstant: 60)
        ])
    }


    // MARK: - Setup Methods

    private func setupCaptionLabel() {
        // Configure the label to display the post's caption
        captionLabel.text = post.caption ?? "No caption available."
        captionLabel.font = .boldSystemFont(ofSize: 16)
        captionLabel.numberOfLines = 0
        captionLabel.textColor = .label
        captionLabel.translatesAutoresizingMaskIntoConstraints = false
    }


    private func setupCommentTableView() {
        // Initialize the custom table view responsible for displaying comments
        commentTableView = CommentTableView(postId: post.id ?? "")
        commentTableView.translatesAutoresizingMaskIntoConstraints = false
    }


    private func setupMessageInputView() {
        messageInputView.translatesAutoresizingMaskIntoConstraints = false
        // Link the send button to the action method
        messageInputView.sendButton.addTarget(self, action: #selector(sendComment), for: .touchUpInside)
    }


    // MARK: - Actions

    /// Handles the process of creating, storing, and displaying a new comment.
    ///
    /// Validates the comment text and current user, then attempts to save the comment
    /// to Firestore and update the post's comment ID list.
    @objc private func sendComment() {
        guard let commentText = messageInputView.textView.text, !commentText.isEmpty else {
            return
        }

        guard let currentUser = Auth.auth().currentUser else { return }


        // Create a new comment object with temporary ID
        var newComment = Comment(user_id: currentUser.uid, post_id: post.id ?? "", id: nil, text: commentText, timestamp: Date())

        // Add the comment document to Firestore
        FirestoreManager.shared.addDocument(to: "comments", data: newComment) { result in
            switch result {
            case .success(let id):
                newComment.id = id
                // Update the document with the permanent ID
                FirestoreManager.shared.updateFields(in: "comments", documentID: id, fields: [Fetch.id : id])
                // Add the new comment ID to the parent post's list
                FirestoreManager.shared.appendToArray(in: Fetch.posts, documentID: self.post.id ?? " ", field: "comment_ids", value: id)

                // Refresh the table view and clear the input field on the main thread
                DispatchQueue.main.async {
                    self.commentTableView.loadComments()
                    self.messageInputView.textView.text = ""
                }

            case .failure(let error):
                print("Could not send comment: \(error)")
            }
        }
    }
}
