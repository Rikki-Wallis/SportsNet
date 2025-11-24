//
//  CommentTableView.swift
//  SportsNet
//
//  Created by Rikki on 7/11/2025.
//

import UIKit
import FirebaseFirestore

class CommentTableView: UIView, UITableViewDelegate, UITableViewDataSource {

    // MARK: - Class Attributes

    private var comments: [Comment] = []
    private var postId: String
    private let tableView = UITableView()


    // MARK: - Initializer

    init(postId: String) {
        self.postId = postId
        super.init(frame: .zero)
        setupTableView()
        loadComments()
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Setup TableView

    private func setupTableView() {
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(CommentTableCell.self, forCellReuseIdentifier: CommentTableCell.identifier)
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 120

        addSubview(tableView)

        // Layout constraints for the table view to fill the entire container
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: topAnchor),
            tableView.leadingAnchor.constraint(equalTo: leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }


    // MARK: - Data Loading

    /// Fetches the comment IDs from the associated post and then loads the corresponding comment documents.
    ///
    /// Reloads the table view upon successful completion and scrolls to the bottom to show the newest comment.
    func loadComments() {
        // Fetch the post document to get the list of comment IDs
        FirestoreManager.shared.fetchDocument(from: Fetch.posts, with: postId, as: Post.self) { result in
            switch result {
            case .success(let post):
                guard let commentIDs = post.comment_ids else {return}
                // Fetch the actual comment documents using the retrieved IDs
                FirestoreManager.shared.fetchDocuments(from: "comments", withIDs: commentIDs, as: Comment.self) { result in
                    switch result {
                    case .success(let comments):
                        self.comments = comments
                        self.tableView.reloadData()
                        // Scroll to the latest comment
                        if self.comments.count > 0 {
                            self.tableView.scrollToRow(at: IndexPath(row: self.comments.count - 1, section: 0), at: .bottom, animated: true)
                        }
                    case .failure(let error):
                        print("Could not fetch comments: \(error)")
                    }
                }
            case .failure(let error):
                print("Could not fetch post: \(error)")
            }
        }
    }


    /// Fetches the user document associated with a given user ID.
    /// - Parameters:
    ///   - userId: The ID of the user to fetch.
    ///   - completion: A closure called with the successfully fetched `User` object.
    private func fetchUser(for userId: String, completion: @escaping (User) -> Void) {
        Firestore.firestore().collection("users").document(userId).getDocument { snapshot, error in
            if let error = error {
                print("Error fetching user: \(error.localizedDescription)")
                return
            }

            guard let user = try? snapshot?.data(as: User.self) else {
                print("Failed to decode user data.")
                return
            }

            completion(user)
        }
    }


    // MARK: - Table View Data Source Methods

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return comments.count
    }


    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: CommentTableCell.identifier, for: indexPath) as! CommentTableCell
        let comment = comments[indexPath.row]

        // Asynchronously fetch the user data needed for the comment cell
        fetchUser(for: comment.user_id) { user in
            cell.configure(with: comment, user: user, displayHandle: true)
        }

        return cell
    }
}
