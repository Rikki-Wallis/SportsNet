//
//  PostHitView.swift
//  SportsNet
//
//  Created by Rikki on 9/10/2025.
//

import UIKit
import FirebaseAuth

protocol PostHitViewDelegate: AnyObject {
    func didTapPostButton(_ view: PostHitView, sport: String, caption: String, players: [String])
    func didUpdateCaption(_ view: PostHitView, caption: String)
    func didSelectPlayers(_ view: PostHitView, players: [String])
}

class PostHitView: PostView, TeamRowViewDelegate {

    // MARK: - Class Attributes

    weak var teamRowDelegate: PostHitViewDelegate?

    // Labels
    let captionLabel = UILabel()
    let addFriendsLabel = UILabel()
    // Table views
    let friendsTableView = TeamRowView()
    // Text Fields
    let captionTextField = UITextField()


    // MARK: - Initialisation

    override init(frame: CGRect) {
        super.init(frame: frame)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Configuration

    /// Returns the array of UI elements to be arranged in the main stack view for the Post Hit post type.
    ///
    /// Configures various elements like labels, text fields, and delegates before returning the arranged views.
    /// - Returns: An array of `UIView` objects for the stack view.
    override func getStackElements() -> [UIView] {

        let elements = [captionLabel, addFriendsLabel, friendsTableView, captionTextField, sportDropDown, postButton]

        // Configure labels
        captionLabel.text = "Caption"
        captionLabel.textAlignment = .left

        addFriendsLabel.text = "Add Friends"
        addFriendsLabel.textAlignment = .left

        // Configure text fields
        captionTextField.placeholder = "Add a caption to your post"

        // Configure player view and delegate
        friendsTableView.delegate = self

        // Turn off translatesAutoresizing for all elements
        for element in elements {
            element.translatesAutoresizingMaskIntoConstraints = false
        }

        // Create horizontal stack for caption label and sport dropdown
        let sportCaptionStack = UIStackView(arrangedSubviews: [captionLabel, sportDropDown])
        sportCaptionStack.axis = .horizontal
        sportCaptionStack.spacing = 12
        sportCaptionStack.translatesAutoresizingMaskIntoConstraints = false

        return [sportCaptionStack, captionTextField, addFriendsLabel, friendsTableView, postButton]
    }


    /// Adds the specific data collected in this view (caption, players) to the post object.
    ///
    /// - Parameter post: The base `Post` object to be updated.
    /// - Returns: The updated `Post` object.
    override func addData(for post: Post) -> Post {
        var updatedPost = post
        updatedPost.caption = captionTextField.text
        updatedPost.players = friendsTableView.players.map { $0.id ?? " " }
        updatedPost.post_type = "hit"
        return updatedPost
    }


    /// Checks if all required fields for a Post Hit post are valid and ready to be submitted.
    ///
    /// - Parameters:
    ///   - post: The `Post` object containing data to be validated.
    ///   - completion: A closure called with a `Result` indicating success or failure with a custom error message.
    override func checkReadyToPost(for post: Post, completion: @escaping (Result<String, Error>) -> Void) {

        // Check caption content
        let caption = captionTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines)
        if caption == nil || caption!.isEmpty {
            completion(.failure(PostValidationError.custom("Caption cannot be empty.")))
            return
        }

        // Check if at least one player is selected
        let players = friendsTableView.players
        if players.isEmpty {
            completion(.failure(PostValidationError.custom("Please select at least one player.")))
            return
        }

        completion(.success("All required fields are valid"))
    }


    /// Clears the input fields specific to the Post Hit view.
    override func clearData() {
        super.clearData()
        captionTextField.text = " "
        friendsTableView.updatePlayers([])
    }


    // MARK: - TeamRowViewDelegate Methods

    /// Handles the action when the 'Add User' button in `friendsTableView` is tapped.
    ///
    /// Presents a `FriendPickerViewController` to allow the user to select players.
    /// - Parameter availableFriends: An array of friends that can be selected (unused in this implementation).
    func didTapAddUser(availableFriends: [User]?) {
        let pickerVC = FriendPickerViewController()
        
        pickerVC.onUsersPicked = { [weak self] selectedUsers in
            // Update the TeamRowView with the selected users
            self?.friendsTableView.updatePlayers(selectedUsers)
        }

        // Present the friend picker modally
        if let topVC = self.parentViewController {
            let nav = UINavigationController(rootViewController: pickerVC)
            topVC.present(nav, animated: true)
        }
    }


    /// Placeholder method for when a user in the row is selected.
    /// - Parameter user: The `User` that was selected.
    func didSelectUser(_ user: User) {
        return
    }
}


// MARK: - Extensions

extension UIView {
    /// Recursively searches the responder chain to find the nearest parent `UIViewController`.
    var parentViewController: UIViewController? {
        var responder: UIResponder? = self
        while let next = responder?.next {
            if let vc = next as? UIViewController {
                return vc
            }
            responder = next
        }
        return nil
    }
}
