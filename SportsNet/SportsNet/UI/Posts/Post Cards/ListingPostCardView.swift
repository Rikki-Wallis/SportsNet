//
//  ListingPostCardView.swift
//  SportsNet
//
//  Created by Rikki on 22/10/2025.
//

import UIKit
import Foundation
import FirebaseAuth

class ListingPostCardView: PostCardView {

    // MARK: - Class Attributes

    let userTypeLabel = UILabel()
    let titleLabel = UILabel()
    let dateTimeLabel = UILabel()
    let locationLabel = UILabel()
    var buttonState: buttonState = .showNone
    var notification: ListingNotification?


    // MARK: - Configuration

    /// Configures the card view specifically for a listing post, setting up the main content with listing details.
    ///
    /// Fetches the sport name and club/user type to display along with the title, date, and location.
    /// - Parameter post: The `Post` data object to configure the view with.
    override func configureWithPost(_ post: Post) {
        self.post = post

        super.configureWithPost(post)

        // Fetch and configure the title label
        if let title = post.title {
            titleLabel.text = title
            titleLabel.textColor = .systemBackground
            titleLabel.textAlignment = .center
            titleLabel.font = UIFont.boldSystemFont(ofSize: 20)
        }

        var sportName: String?
        let group = DispatchGroup()
        group.enter()

        // Asynchronously fetch the sport name
        FirestoreManager.shared.fetchField(
            for: Fetch.sports,
            with: post.sport_id,
            fieldName: Fetch.name,
            as: String.self
        ) { result, error in
            if let error = error {
                print("Error occurred fetching sport in ListingPostCard: \(error)")
            } else if let result = result {
                sportName = result
            } else {
                print("No sport found for ListingPostCard")
            }
            group.leave()
        }

        // Once the sport name is available, update the user type label with sport and club/athlete status
        group.notify(queue: .main) {
            if let teamName = post.club {
                // Fetch club name if a club ID is present
                FirestoreManager.shared.fetchDocument(from: Fetch.clubs, with: teamName, as: Club.self) { result in
                    switch result {
                    case .success(let club):
                        self.userTypeLabel.text = "\(sportName ?? "") : \(club.displayName)"
                    case .failure(let error):
                        print("Failed to fetch club: \(error)")
                    }
                }
            } else {
                // Default to Athlete if no club is associated
                self.userTypeLabel.text = "\(sportName ?? "") : Athlete"
            }

            self.userTypeLabel.textColor = .systemBackground
            self.userTypeLabel.textAlignment = .center
            self.userTypeLabel.font = UIFont.systemFont(ofSize: 10)
        }

        // Format and set the date/time label
        if let date = post.date {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            dateTimeLabel.text = formatter.string(from: date)
            dateTimeLabel.textColor = .systemBackground
            dateTimeLabel.textAlignment = .center
        }

        // Set the location label
        if let location = post.location?.name {
            locationLabel.text = location
            locationLabel.textColor = .systemBackground
            locationLabel.textAlignment = .center
        }

        // Arrange all labels in a vertical stack
        let stack = UIStackView(arrangedSubviews: [titleLabel, userTypeLabel, locationLabel, dateTimeLabel])
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false

        // Add the stack to the content container and apply constraints
        contentContainer.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentContainer.topAnchor),
            stack.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor)
        ])
    }


    /// Configures and returns the view to be displayed in the bottom bar based on the current `buttonState`.
    ///
    /// - Returns: A `UIView` representing the configured bottom bar content.
    override func configureBottomBar() -> UIView {
        configureButtonState()

        switch buttonState {
        case .showAccept:
            return configureAcceptBottomBar()
        case .showDecline:
            return configureDeclineBottomBar()
        case .showNone:
            // Return a minimal view when no buttons are needed
            let stack = UIStackView()
            stack.heightAnchor.constraint(equalToConstant: 1).isActive = true
            return stack
        case .showBoth:
            // Listing posts do not use the 'showBoth' state, fall back to super implementation (which will likely return an empty view)
            return super.configureBottomBar()
        }
    }


    // MARK: - Button State Logic

    /// Determines and sets the appropriate interaction state (`buttonState`) for the current user viewing the listing post.
    func configureButtonState() {
        guard let currentUserID = Auth.auth().currentUser?.uid else {
            print("No current user found")
            self.buttonState = .showNone
            return
        }

        // If the post creator is viewing their own post, show no buttons
        if post.user_id == currentUserID {
            self.buttonState = .showNone
            return
        }

        // Determine button state based on current user's participation status
        let isAccepted = post.accepted?.contains(currentUserID) ?? false
        let isDeclined = post.declined?.contains(currentUserID) ?? false

        if isAccepted {
            self.buttonState = .showDecline
        } else if isDeclined {
            self.buttonState = .showAccept
        } else {
            // Default action: if neither accepted nor declined, show the 'Accept' option
            self.buttonState = .showAccept
        }

        print("ListingPostCard button state = \(buttonState)")
    }


    // MARK: - Bottom Bar Configurations

    /// Creates and returns a stack view containing the 'Accept' button.
    ///
    /// - Returns: An `UIStackView` configured with an 'Accept' button.
    func configureAcceptBottomBar() -> UIStackView {
        // Create a fresh button for the 'Accept' action
        let freshAcceptButton = UIButton(type: .system)
        freshAcceptButton.setTitle("Accept", for: .normal)
        freshAcceptButton.setTitleColor(.systemBackground, for: .normal)
        freshAcceptButton.backgroundColor = .systemGreen
        freshAcceptButton.layer.cornerRadius = 8
        freshAcceptButton.clipsToBounds = true
        freshAcceptButton.translatesAutoresizingMaskIntoConstraints = false
        freshAcceptButton.addTarget(self, action: #selector(acceptButtonTapped), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [freshAcceptButton])
        stack.axis = .horizontal
        stack.spacing = 8
        stack.distribution = .fillEqually

        NSLayoutConstraint.activate([
            freshAcceptButton.heightAnchor.constraint(equalToConstant: 44)
        ])

        return stack
    }


    /// Creates and returns a stack view containing the 'Decline' button.
    ///
    /// - Returns: An `UIStackView` configured with a 'Decline' button.
    func configureDeclineBottomBar() -> UIStackView {
        // Create a fresh button for the 'Decline' action
        let freshDeclineButton = UIButton(type: .system)
        freshDeclineButton.setTitle("Decline", for: .normal)
        freshDeclineButton.setTitleColor(.systemBackground, for: .normal)
        freshDeclineButton.backgroundColor = .systemRed
        freshDeclineButton.layer.cornerRadius = 8
        freshDeclineButton.clipsToBounds = true
        freshDeclineButton.translatesAutoresizingMaskIntoConstraints = false
        freshDeclineButton.addTarget(self, action: #selector(declineButtonTapped), for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [freshDeclineButton])
        stack.axis = .horizontal
        stack.spacing = 8
        stack.distribution = .fillEqually

        NSLayoutConstraint.activate([
            freshDeclineButton.heightAnchor.constraint(equalToConstant: 44)
        ])

        return stack
    }


    // MARK: - Actions

    /// Handles the user accepting the listing.
    ///
    /// Adds the current user's ID to the post's accepted array, updates the post in Firestore,
    /// creates a new notification for the post's owner, and reconfigures the card view.
    @objc func acceptButtonTapped() {
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }

        if post.accepted == nil { post.accepted = [] }

        // Add user to accepted array
        if !(post.accepted?.contains(currentUserID) ?? false) {
            post.accepted?.append(currentUserID)
        }

        print("✅ ListingPostCard - User accepted")
        // Update the post document
        FirestoreManager.shared.setDocument(to: Fetch.posts, with: post.id ?? " ", data: post)

        // Create and save a new listing notification
        var notification = ListingNotification(id: nil, post_id: post.id ?? " ", user_id: currentUserID)
        FirestoreManager.shared.addDocument(to: "notifications", data: notification) {result in
            switch result {
            case .success(let notifID):
                // Update notification document with its new ID
                notification.id = notifID
                FirestoreManager.shared.setDocument(to: "notifications", with: notifID, data: notification)
                // Add the notification ID to the post owner's feed
                FirestoreManager.shared.appendToArray(in: Fetch.users, documentID: self.post.user_id, field: "listing_notifications", value: notifID)
                self.notification = notification
            case .failure(let error):
                print("Failed to create notification: \(error)")
            }
        }

        // Refresh the view to show the new button state
        reconfigure(post)
    }


    /// Handles the user declining or un-accepting the listing.
    ///
    /// Removes the current user's ID from the post's accepted array, and removes the associated listing notification
    /// from the post owner's notification feed.
    @objc func declineButtonTapped() {
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }

        if post.accepted == nil { post.accepted = [] }

        // Remove user from accepted array
        if let index = post.accepted?.firstIndex(of: currentUserID) {
            post.accepted?.remove(at: index)
        }

        // Fetch the corresponding notification to remove it from the post owner's feed
        FirestoreManager.shared.fetchDocumentsWhere(from: "notifications", field: "user_id", isEqualTo: currentUserID, as: ListingNotification.self) { result in
            switch result {
            case .success(let notifications):
                // Find the notification that matches this specific post ID
                for notification in notifications {
                    if notification.post_id == self.post.id {
                        let notificationUser = self.post.user_id
                        // Fetch the user who created the post
                        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: notificationUser, as: User.self) { result in
                            switch result {
                            case .success(var user):
                                // Remove the notification ID from the user's notification list
                                guard var userNotifications = user.listing_notifications else {return}
                                guard let notificationID = notification.id else {return}

                                if userNotifications.contains(notificationID) {
                                    userNotifications.remove(at: userNotifications.firstIndex(of: notificationID) ?? 0)
                                    user.listing_notifications = userNotifications
                                    // Update the user document
                                    FirestoreManager.shared.setDocument(to: Fetch.users, with: notificationUser, data: user)
                                }
                            case .failure(let error):
                                print("Could not fetch user: \(error)")
                            }
                        }
                    }
                }
            case .failure(let error):
                print("Could not fetch notification: \(error)")

            }
        }

        // Refresh the view to show the new button state
        reconfigure(post)
    }
}
