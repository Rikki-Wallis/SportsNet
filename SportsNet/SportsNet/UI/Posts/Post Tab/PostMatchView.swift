//
//  PostMatchView.swift
//  SportsNet
//
//  Created by Rikki on 9/10/2025.
//

import UIKit
import FirebaseAuth

class PostMatchView: PostView, TeamRowViewDelegate {

    // MARK: - Class Attributes

    weak var teamRowDelegate: PostHitViewDelegate?

    // Labels
    let captionLabel = UILabel()
    let opponentLabel = UILabel()
    let scoreLabel = UILabel()
    let winnerLabel = UILabel()

    // Buttons
    let winnerPickerButton = UISegmentedControl()
    let playersButton = TeamRowView()

    // Text Fields
    let captionTextField = UITextField()
    let scoreTextField = UITextField()


    // MARK: - Initialisation

    override init(frame: CGRect) {
        super.init(frame: frame)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Overidden Methods

    /// Returns the array of UI elements to be arranged in the main stack view for the Post Match post type.
    ///
    /// Configures labels, text fields, the opponent selector, and the segmented control for the winner selection.
    /// - Returns: An array of `UIView` objects for the stack view.
    override func getStackElements() -> [UIView] {
        // Elements used for configuration and layout
        let labels = [captionLabel, opponentLabel, scoreLabel, winnerLabel]
        let elements = [captionLabel, opponentLabel, scoreLabel, sportDropDown, winnerPickerButton, captionTextField, scoreTextField, winnerLabel]

        // Set label text
        captionLabel.text = "Caption"
        opponentLabel.text = "Add Opponent"
        scoreLabel.text = "Score"
        winnerLabel.text = "Winner"

        // Align labels to the left
        for label in labels {
            label.textAlignment = .left
        }

        // Configure player view delegate for opponent selection
        playersButton.delegate = self

        // Extra label setup
        winnerLabel.textAlignment = .right

        // Add placeholders to text fields
        captionTextField.placeholder = "Enter a caption"
        scoreTextField.placeholder = "Enter the score"

        // Configure Winner Picker segmented control
        winnerPickerButton.insertSegment(withTitle: "You", at: 0, animated: false)
        winnerPickerButton.insertSegment(withTitle: "Opponent", at: 1, animated: false)
        winnerPickerButton.selectedSegmentIndex = 0 // default selection


        // Turn off translatesAutoresizing for all elements
        for element in elements {
            element.translatesAutoresizingMaskIntoConstraints = false
        }


        // Create horizontal stack for caption label and sport dropdown
        let captionLblSportDropStack = UIStackView(arrangedSubviews: [captionLabel, sportDropDown])
        captionLblSportDropStack.axis = .horizontal
        captionLblSportDropStack.spacing = 12
        captionLblSportDropStack.translatesAutoresizingMaskIntoConstraints = false

        // Create horizontal stack for score and winner labels
        let scoreWinnerLblStack = UIStackView(arrangedSubviews: [scoreLabel, winnerLabel])
        scoreWinnerLblStack.axis = .horizontal
        scoreWinnerLblStack.spacing = 12
        scoreWinnerLblStack.translatesAutoresizingMaskIntoConstraints = false

        // Create horizontal stack for score text field and winner segmented control
        let scoreWinnerElements = UIStackView(arrangedSubviews: [scoreTextField, winnerPickerButton])
        scoreWinnerElements.axis = .horizontal
        scoreWinnerElements.spacing = 32
        scoreWinnerElements.translatesAutoresizingMaskIntoConstraints = false

        // Return the final arranged elements for the main stack
        return [captionLblSportDropStack, captionTextField, opponentLabel, playersButton, scoreWinnerLblStack, scoreWinnerElements, postButton]
    }


    /// Checks if all required fields for a Post Match post are valid and ready to be submitted.
    ///
    /// - Parameters:
    ///   - post: The `Post` object containing data to be validated.
    ///   - completion: A closure called with a `Result` indicating success or failure with a custom error message.
    override func checkReadyToPost(for post: Post, completion: @escaping (Result<String, Error>) -> Void) {
        // Check selected opponents/players
        let players = playersButton.players
        if players.isEmpty {
            completion(.failure(PostValidationError.custom("Please select at least one opponent.")))
            return
        }

        // Check caption content
        let caption = captionTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines)
        if caption == nil || caption!.isEmpty {
            completion(.failure(PostValidationError.custom("Caption cannot be empty.")))
            return
        }

        // Check score content
        let score = scoreTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines)
        if score == nil || score!.isEmpty {
            completion(.failure(PostValidationError.custom("Score cannot be empty.")))
            return
        }

        completion(.success("All required fields are valid"))
    }


    /// Adds the specific data collected in this view (caption, score, winner, players) to the post object.
    ///
    /// - Parameter post: The base `Post` object to be updated.
    /// - Returns: The updated `Post` object.
    override func addData(for post: Post) -> Post {
        var updatedPost = post
        updatedPost.caption = captionTextField.text
        updatedPost.score = scoreTextField.text
        updatedPost.winner = winnerPickerButton.titleForSegment(at: winnerPickerButton.selectedSegmentIndex)
        updatedPost.players = playersButton.players.map { $0.id ?? " " }
        updatedPost.post_type = "match"
        return updatedPost

    }


    /// Clears the input fields specific to the Post Match view.
    override func clearData() {
        super.clearData()
        captionTextField.text = ""
        scoreTextField.text = ""
        playersButton.players = []
    }


    // MARK: - TeamRowViewDelegate Methods

    /// Handles the action when the 'Add User' button in `playersButton` is tapped.
    ///
    /// Presents a `FriendPickerViewController` to allow the user to select opponents.
    /// - Parameter availableFriends: An array of friends that can be selected (unused in this implementation).
    func didTapAddUser(availableFriends: [User]?) {
        let pickerVC = FriendPickerViewController()

        pickerVC.onUsersPicked = { [weak self] selectedUsers in
            // Update the TeamRowView with the selected users/opponents
            self?.playersButton.updatePlayers(selectedUsers)
        }

        // Present the friend picker modally
        if let topVC = self.postMatchFriendsViewController {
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
    var postMatchFriendsViewController: UIViewController? {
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
