//
//  PostScheduleView.swift
//  SportsNet
//
//  Created by Rikki on 9/10/2025.
//
import Foundation
import UIKit
import FirebaseAuth

class PostScheduleView: PostView, TeamRowViewDelegate {

    // MARK: - Class Attributes

    weak var teamRowDelegate: PostHitViewDelegate?
    private var initialDate: Date?

    // Labels
    let dateTimeLabel = UILabel()
    let locationLabel = UILabel()

    // Buttons
    let clubDropDown = DropdownButton<Club>()
    let teamDropDown = DropdownButton<Team>()
    let datePicker = UIDatePicker()
    let locationButton = LocationButton()
    let gameOrTrainingButton = UISegmentedControl()

    // Custom player view
    let playerView = TeamRowView()


    // MARK: - Initialisation

    override init(frame: CGRect) {
        super.init(frame: frame)
        // Store the initial date/time for validation checks
        initialDate = Date()
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Overridden Methods

    /// Returns the array of UI elements to be arranged in the main stack view for the Schedule post type.
    ///
    /// Configures dropdowns for club and team selection, the date picker, location button, and the game/training segmented control.
    /// - Returns: An array of `UIView` objects for the stack view.
    override func getStackElements() -> [UIView] {
        // Elements used for configuration and layout
        let labels = [dateTimeLabel, locationLabel]
        var elements = [dateTimeLabel, locationLabel, clubDropDown, teamDropDown, datePicker, locationButton, gameOrTrainingButton, postButton, playerView]

        // Set label text
        dateTimeLabel.text = "Date & Time"
        locationLabel.text = "Location"

        // Align labels to the left
        for label in labels {
            label.textAlignment = .left
        }

        // Configure Teams Drop Down by fetching managed clubs/teams
        guard let user = Auth.auth().currentUser else {
            return []
        }

        // Fetch the current user document
        let group = DispatchGroup()
        group.enter()
        var userDoc: User?
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: user.uid, as: User.self) { result in
            switch result {
            case .success(let user):
                userDoc = user
            case .failure(let error):
                print("error fetching user: \(error)")
                return
            }
            group.leave()
        }

        // Once the user document is fetched, configure the club dropdown
        group.notify(queue: .main) {

            let owned_clubs = userDoc!.owned_clubs
            let managed_clubs = userDoc!.managed_clubs
            let allClubs = (owned_clubs ?? []) + (managed_clubs ?? [])

            // Configure club dropdown if the user manages any clubs
            if (owned_clubs != nil && !(owned_clubs?.isEmpty ?? true)) || (managed_clubs != nil && !(managed_clubs?.isEmpty ?? true)) {

                print("Entering club configuration")

                // Fetch clubs data
                FirestoreManager.shared.fetchDocuments(from: Fetch.clubs, withIDs: allClubs, as: Club.self) { result in
                    switch result {
                    case .success(let clubs):
                        print("Configuring club dropdown")
                        // Configure the club dropdown with a handler to update the team dropdown
                        self.clubDropDown.configure(title: "Club", items: clubs) { selectedClub in
                            self.updateTeamsForClub(selectedClub)
                        }
                    case .failure(let error):
                        print("Failed fetching clubs: \(error)")
                    }
                }
            }
        }

        // Configure player view delegate
        playerView.delegate = self

        // Configure Date Picker appearance
        datePicker.contentHorizontalAlignment = .leading
        datePicker.setContentHuggingPriority(.required, for: .horizontal)

        // Configure segmented button for Game/Training selection
        gameOrTrainingButton.insertSegment(withTitle: "Training", at: 0, animated: false)
        gameOrTrainingButton.insertSegment(withTitle: "Game", at: 1, animated: false)
        gameOrTrainingButton.selectedSegmentIndex = 0 // default selection

        // Turn off translatesAutoresizing for all elements
        for element in elements {
            element.translatesAutoresizingMaskIntoConstraints = false
        }

        // Create horizontal stack for Date/Time and Location labels
        let secondStack = UIStackView(arrangedSubviews: [dateTimeLabel, locationLabel])
        secondStack.axis = .horizontal
        secondStack.spacing = 12
        secondStack.translatesAutoresizingMaskIntoConstraints = false

        // Create horizontal stack for Date Picker and Location Button
        let thirdStack = UIStackView(arrangedSubviews: [datePicker, locationButton])
        thirdStack.axis = .horizontal
        thirdStack.spacing = 12
        thirdStack.translatesAutoresizingMaskIntoConstraints = false

        // Create horizontal stack for sport, club, and team dropdowns
        let firstStack = UIStackView(arrangedSubviews: [sportDropDown, clubDropDown, teamDropDown])
        firstStack.axis = .horizontal
        firstStack.spacing = 12
        firstStack.translatesAutoresizingMaskIntoConstraints = false
        firstStack.distribution = .fillEqually

        // Return the final arranged elements
        return [ firstStack, gameOrTrainingButton, secondStack, thirdStack, playerView, postButton ]
    }


    /// Checks if all required fields for a Schedule post are valid and ready to be submitted.
    ///
    /// - Parameters:
    ///   - post: The `Post` object containing data to be validated.
    ///   - completion: A closure called with a `Result` indicating success or failure with a custom error message.
    override func checkReadyToPost(for post: Post, completion: @escaping (Result<String, Error>) -> Void) {
        // Check selected players
        let players = playerView.players
        if players.isEmpty {
            completion(.failure(PostValidationError.custom("Please select at least one player.")))
            return
        }

        // Check that datePicker has been changed from its initial value
        if initialDate == datePicker.date {
            completion(.failure(PostValidationError.custom("Please enter a valid date for the schedule")))
            return
        }

        // Check team selection
        if teamDropDown.selectedItem == nil {
            completion(.failure(PostValidationError.custom("Must select a team")))
            return
        }

        // Check location selected
        if locationButton.selectedLocation == nil {
            completion(.failure(PostValidationError.custom("Please select a location.")))
            return
        }

        completion(.success("All required fields are valid"))
    }


    /// Adds the specific data collected in this view (location, date, team, club, players, schedule type) to the post object.
    ///
    /// Also handles the creation of a new `Game` document if the schedule type is "Game".
    /// - Parameter post: The base `Post` object to be updated.
    /// - Returns: The updated `Post` object.
    override func addData(for post: Post) -> Post {
        var updatedPost = post
        updatedPost.location = locationButton.selectedLocation
        updatedPost.date = datePicker.date
        updatedPost.team = teamDropDown.selectedItem?.id
        updatedPost.club = clubDropDown.selectedItem?.id
        updatedPost.players = playerView.players.map { $0.id ?? " " }
        updatedPost.accepted = []
        updatedPost.declined = []

        updatedPost.post_type = "schedule"
        let selectedType = gameOrTrainingButton.titleForSegment(at: gameOrTrainingButton.selectedSegmentIndex)

        if selectedType == "Training" {
            updatedPost.schedule_type = "training"

        } else if selectedType == "Game" {
            updatedPost.schedule_type = "game"

            // Construct and attempt to save a new Game document
            var newGame = Game(id: nil, team_id: teamDropDown.selectedItem?.id ?? " ", club_id: clubDropDown.selectedItem?.id ?? " ", status: PostStatus.scheduled, friendly_score: 0, opponent_score: 0, attended: [], players: playerView.players.map { $0.id ?? " " } , accepted: [], declined: [], location: locationButton.selectedLocation, date: datePicker.date)

            FirestoreManager.shared.addDocument(to: "games", data: newGame) { result in
                switch result {
                case .success(let refID):
                    // Update the newly created game with its ID and link it to the post
                    newGame.id = refID
                    updatedPost.game_id = refID
                    FirestoreManager.shared.setDocument(to: "games", with: refID, data: newGame)
                case .failure(let error):
                    print("Game could not be created: \(error)")
                }
            }
        }
        return updatedPost
    }


    /// Clears the input fields specific to the Post Schedule view.
    override func clearData() {
        super.clearData()
        locationButton.resetLocation()
        teamDropDown.clearSelection(defaultTitle: "Team")
        datePicker.date = Date()
        playerView.players = []
    }


    // MARK: - Delegate Methods:

    /// Handles the action when the 'Add User' button in `playerView` is tapped.
    ///
    /// Presents a `FriendPickerViewController` to allow the user to select players.
    /// - Parameter availableFriends: An array of friends that can be selected (unused in this implementation).
    func didTapAddUser(availableFriends: [User]?) {
        let pickerVC = FriendPickerViewController()
        
        pickerVC.overrideFriends = self.playerView.players
        
        
        pickerVC.selectedFriends = self.playerView.players.filter { self.playerView.selectedPlayers.contains($0.id ?? "") }
        
        pickerVC.onUsersPicked = { [weak self] selectedUsers in
            // Update the TeamRowView with the selected users
            self?.playerView.updatePlayers(selectedUsers)
            
            // Ensure the selected IDs are also updated
            let selectedIDs = selectedUsers.compactMap { $0.id }
            self?.playerView.setSelectedPlayers(selectedIDs)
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


    /// Fetches and configures the team dropdown based on the selected club.
    ///
    /// Also fetches and updates the `playerView` with the players belonging to the selected team.
    /// - Parameter club: The selected `Club` object.
    func updateTeamsForClub(_ club: Club) {
        FirestoreManager.shared.fetchDocuments(from: Fetch.teams, withIDs: club.teams ?? [], as: Team.self) { result in
            switch result {
            case .success(let teams):
                // Configure the team dropdown with a handler to update players
                self.teamDropDown.configure(title: "Team", items: teams) { selectedTeam in
                    print("Selected Team: \(selectedTeam.name)")
                    FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: selectedTeam.players_id ?? [], as: User.self) { result in
                        switch result {
                        case .success(let users):
                            print("Fetched Users for Team: \(users.count)")
                            self.playerView.players = users
                        case .failure(let error):
                            print("Error fetching players: \(error)")
                        }
                    }
                }
            case .failure(let error):
                print("failed fetching teams: \(error)")
            }
        }
    }
}


// MARK: - Extensions

extension UIView {
    /// Recursively searches the responder chain to find the nearest parent `UIViewController`.
    var postListingFriendPickerViewController: UIViewController? {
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
