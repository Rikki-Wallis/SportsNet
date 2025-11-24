//
//  PostTableViewController.swift
//  SportsNet
//
//  Created by Rikki on 8/10/2025.
//

import UIKit
import FirebaseAuth

class PostTableViewController: UITableViewController {

    // MARK: - Class Attributes

    let cells = ["Listing", "Schedule", "Hit", "Match"]
    var previousScreen: UIView? = nil
    var currentScreen: UIView? = nil
    let listingView = PostListingView()
    let hitView = PostHitView()
    let matchView = PostMatchView()
    let scheduleView = PostScheduleView()
    var currentPostView: (UIView & PostViewDelegate)?


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
    }


    // MARK: - Table view data source

    override func numberOfSections(in tableView: UITableView) -> Int {
        return cells.count
    }


    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return 1
    }


    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        let identifier = cells[indexPath.section]
        let cell = tableView.dequeueReusableCell(withIdentifier: identifier, for: indexPath)

        return cell
    }


    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let selectedPost = cells[indexPath.section]

        var newView: UIView?

        // Store the currently displayed view to remove it later
        let previousScreen = currentScreen

        // Determine which specific post creation view to load
        if selectedPost == "Listing" {
             newView = listingView
        } else if selectedPost == "Schedule" {
             newView = scheduleView
        } else if selectedPost == "Hit" {
            newView = hitView
        } else if selectedPost == "Match" {
            newView = matchView
        }

        // Stop if no new view was selected (e.g., if "Training" was selected without a corresponding view)
        guard let newView = newView else { return }

        // Remove the previously displayed screen
        previousScreen?.removeFromSuperview()

        // Update current screen references
        currentScreen = newView
        currentPostView = newView as? (UIView & PostViewDelegate)

        // Attach the post button action if the new view conforms to PostViewDelegate
        if let postView = newView as? PostViewDelegate {
            postView.postButton.addTarget(self, action: #selector(postButtonTapped), for: .touchUpInside)
        }


        // Add and constrain the new post view
        newView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(newView)
        NSLayoutConstraint.activate([
            newView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            // Position the new view below the table content
            newView.topAnchor.constraint(equalTo: view.bottomAnchor, constant: tableView.contentSize.height + 8),
            newView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            newView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
        ])
    }


    // MARK: - Delegate Protocols

    /// Presents a UIAlertController to the user.
    ///
    /// - Parameter alert: The `UIAlertController` to be displayed.
    func showAlert(_ alert: UIAlertController) {
        self.present(alert, animated: true)
    }


    // MARK: - Actions

    /// Handles the action when the post button is tapped on any active post view.
    ///
    /// Validates the base post data, runs post-specific validation, aggregates post data,
    /// uploads the post to Firestore, and updates related user/club feeds.
    @objc func postButtonTapped() {

        guard let currentPostView = currentPostView else {
            print("No post view is active")
            return
        }

        guard let user = Auth.auth().currentUser else { return }

        // Validate sport selection before proceeding
        guard let sportID = currentPostView.sportDropDown.selectedItem?.id else {
            let failureAlert = UIAlertController(
                title: "Validation Error",
                message: "Please select a sport before posting.",
                preferredStyle: .alert
            )
            failureAlert.addAction(UIAlertAction(title: "OK", style: .default))
            self.present(failureAlert, animated: true)
            return
        }

        // Create the base Post object
        let basePost = Post(
            user_id: user.uid,
            sport_id: sportID,
            created_at: Date(),
            likes_count: 0,
            comments_count: 0,
            post_type: nil,
            players: nil,
            winner: nil,
            title: nil,
            caption: nil,
            club: nil,
            team: nil,
            date: nil,
            location: nil,
            like_ids: [],
            comment_ids: [])

        // Perform post-specific validation
        currentPostView.checkReadyToPost(for: basePost) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success:
                    // Aggregate post-specific data
                    var completedPost = currentPostView.addData(for: basePost)

                    // Upload the complete post to Firestore
                    FirestoreManager.shared.addDocument(to: Fetch.posts, data: completedPost) { result in
                        DispatchQueue.main.async {
                            switch result {
                            case .success(let documentID):
                                completedPost.id = documentID

                                // Update the post's document with its ID
                                FirestoreManager.shared.updateFields(in: Fetch.posts, documentID: documentID, fields: ["id": documentID]) { _ in }

                                // Add post ID to the user's own posts array
                                FirestoreManager.shared.appendToArray(in: Fetch.users, documentID: completedPost.user_id, field: Fetch.posts, value: completedPost.id) { _ in }

                                // If a club is associated, add the post to the club's posts array
                                if let clubID = completedPost.club {
                                    FirestoreManager.shared.appendToArray(in: Fetch.clubs, documentID: clubID, field: Fetch.posts, value: completedPost.id)
                                }

                                // Add post ID to the user's own feed
                                FirestoreManager.shared.appendToArray(in: Fetch.users, documentID: completedPost.user_id, field: Fetch.feed, value: completedPost.id) { _ in }

                                // Add post ID to all followers' feeds
                                FirestoreManager.shared.fetchDocument(from: Fetch.users, with: completedPost.user_id, as: User.self) { fetchResult in
                                    switch fetchResult {
                                    case .success(let user):
                                        for followerID in user.followers ?? [] {
                                            FirestoreManager.shared.appendToArray(in: Fetch.users, documentID: followerID, field: Fetch.feed, value: completedPost.id) { _ in }
                                        }

                                        // Add post ID to club members who may not follow the user
                                        if let clubID = completedPost.club {
                                            FirestoreManager.shared.fetchDocument(from: Fetch.clubs, with: clubID, as: Club.self) { result in
                                                switch result {
                                                case .success(let club):
                                                    FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: club.players ?? [], as: User.self) { result in
                                                        switch result {
                                                        case .success(let users):
                                                            for user in users {
                                                                guard let feed = user.feed else { continue }

                                                                // Only append if the post isn't already in the member's feed
                                                                if feed.contains(completedPost.id ?? " ") {
                                                                    let _ : String?
                                                                } else {
                                                                    FirestoreManager.shared.appendToArray(in: Fetch.users, documentID: user.id ?? " ", field: Fetch.feed, value: completedPost.id ?? " ")
                                                                }
                                                            }
                                                        case .failure(let error):
                                                            print("Encountered error: \(error)")
                                                        }
                                                    }
                                                case .failure(let error):
                                                    print("Encountered Error: \(error)")
                                                }
                                            }
                                        }

                                    case .failure(let error):
                                    print("Error fetching user followers: \(error)")
                                    }
                                }

                                // Show success alert and navigate back
                                let successAlert = UIAlertController(
                                    title: "Success",
                                    message: "Post created successfully!",
                                    preferredStyle: .alert
                                )
                                successAlert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
                                    self?.navigationController?.popViewController(animated: true)
                                })
                                self?.present(successAlert, animated: true)

                                currentPostView.clearData()

                            case .failure(let error):
                                // Show failure alert for upload error
                                let failureAlert = UIAlertController(
                                    title: "Error",
                                    message: "Failed to post: \(error.localizedDescription)",
                                    preferredStyle: .alert
                                )
                                failureAlert.addAction(UIAlertAction(title: "OK", style: .default))
                                self?.present(failureAlert, animated: true)
                            }
                        }
                    }

                case .failure(let error):
                    // Show failure alert for validation error
                    let failureAlert = UIAlertController(
                        title: "Validation Error",
                        message: error.localizedDescription,
                        preferredStyle: .alert
                    )
                    failureAlert.addAction(UIAlertAction(title: "OK", style: .default))
                    self?.present(failureAlert, animated: true)
                }
            }
        }
    }
}
