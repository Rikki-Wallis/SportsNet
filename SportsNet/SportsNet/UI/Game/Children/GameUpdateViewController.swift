//
//  GameUpdateViewController.swift
//  SportsNet
//

import UIKit

public class GameUpdateViewController: UIViewController {

    // MARK: - Status Definition
    
    // Define the possible statuses and their corresponding Firestore values
    let gameStatuses = ["Scheduled", "Ongoing", "Completed"]


    // MARK: - Class Attributes

    var game: Game
    var team: Team?
    
    /// Holds all players who are part of the team/game. Used by the friend picker.
    private var allGamePlayers: [User] = []
    
    // Store the current selected status
    private var currentStatus: String


    // MARK: - UI Elements
    
    // New UI Elements for Status
    private let statusHeadingLabel = UILabel()
    private let statusPicker = UIPickerView()
    private let statusStack = UIStackView()

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    private let attendanceHeadingLabel = UILabel()
    private let attendanceTeamRow = TeamRowView()

    private let scoreHeadingLabel = UILabel()
    private let friendlyScoreField = UITextField()
    private let opponentScoreField = UITextField()
    private let scoreStack = UIStackView()

    private let infoHeadingLabel = UILabel()
    private let infoTextView = UITextView()

    private let saveButton = UIButton(type: .system)


    // MARK: - Initialization

    /// Initializes the view controller with the game data and the team context.
    ///
    /// - Parameters:
    ///   - game: The `Game` object to be updated.
    ///   - team: The context `Team` object, used to determine the list of available players.
    init(game: Game, team: Team?) {
        self.game = game
        // Initialize currentStatus with the game's existing status, defaulting to "Scheduled"
        self.currentStatus = game.status ?? "Scheduled"
        self.team = team
        super.init(nibName: nil, bundle: nil)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Lifecycle

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        configureUI()
        configureLayout()
        populateData()
    }


    // MARK: - View Setup

    /// Configures the visual appearance and hierarchy of all UI elements.
    private func configureUI() {
        // Setup scroll view and stack view
        view.addSubview(scrollView)
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        contentStack.axis = .vertical
        contentStack.spacing = 20
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        // Configure heading labels' font and color
        [statusHeadingLabel, attendanceHeadingLabel, scoreHeadingLabel, infoHeadingLabel].forEach {
            $0.font = .boldSystemFont(ofSize: 18)
            $0.textColor = .label
        }
        
        // Configure new Status Heading and Picker
        statusHeadingLabel.text = "Game Status"
        statusPicker.delegate = self
        statusPicker.dataSource = self
        
        // Setup Status Stack
        statusStack.axis = .vertical
        statusStack.spacing = 10
        statusStack.addArrangedSubview(statusHeadingLabel)
        statusStack.addArrangedSubview(statusPicker)

        // Configure existing labels (Emojis removed)
        attendanceHeadingLabel.text = "Attendance"
        scoreHeadingLabel.text = "Game Score"
        infoHeadingLabel.text = "Game Information"

        // Configure attendance row for player selection
        attendanceTeamRow.showAddButton = true
        attendanceTeamRow.delegate = self
        attendanceTeamRow.handleColor = .black
        attendanceTeamRow.players = []

        // Configure score fields for numeric input
        friendlyScoreField.placeholder = "Our Score"
        opponentScoreField.placeholder = "Opponent Score"
        [friendlyScoreField, opponentScoreField].forEach {
            $0.borderStyle = .roundedRect
            $0.keyboardType = .numberPad
            $0.textAlignment = .center
            $0.widthAnchor.constraint(equalToConstant: 80).isActive = true
        }

        // Setup horizontal stack for scores
        scoreStack.axis = .horizontal
        scoreStack.alignment = .center
        scoreStack.spacing = 12
        scoreStack.addArrangedSubview(friendlyScoreField)

        let dashLabel = UILabel()
        dashLabel.text = "-"
        dashLabel.font = .boldSystemFont(ofSize: 22)
        // CRITICAL FIX: Center the hyphen
        dashLabel.setContentHuggingPriority(.required, for: .horizontal)
        scoreStack.addArrangedSubview(dashLabel)

        scoreStack.addArrangedSubview(opponentScoreField)

        // Configure info text view appearance
        infoTextView.layer.borderColor = UIColor.systemGray4.cgColor
        infoTextView.layer.borderWidth = 1
        infoTextView.layer.cornerRadius = 8
        infoTextView.font = .systemFont(ofSize: 16)
        infoTextView.textColor = .label
        infoTextView.isScrollEnabled = false
        infoTextView.heightAnchor.constraint(equalToConstant: 120).isActive = true

        // Configure save button appearance (FIX: Updated styling)
        saveButton.setTitle("Save Updates", for: .normal)
        saveButton.titleLabel?.font = .boldSystemFont(ofSize: 18)
        saveButton.backgroundColor = .label // Black/Dark gray
        saveButton.tintColor = .systemBackground // White
        saveButton.layer.cornerRadius = 10
        saveButton.heightAnchor.constraint(equalToConstant: 50).isActive = true
        saveButton.addTarget(self, action: #selector(didTapSave), for: .touchUpInside)

        // Add all sections to the main content stack
        contentStack.addArrangedSubview(statusStack)
        contentStack.addArrangedSubview(attendanceHeadingLabel)
        contentStack.addArrangedSubview(attendanceTeamRow)
        contentStack.addArrangedSubview(scoreHeadingLabel)
        contentStack.addArrangedSubview(scoreStack)
        contentStack.addArrangedSubview(infoHeadingLabel)
        contentStack.addArrangedSubview(infoTextView)
        contentStack.addArrangedSubview(saveButton)
    }


    /// Establishes the Auto Layout constraints for the scroll view and its content stack.
    private func configureLayout() {
        NSLayoutConstraint.activate([
            // Scroll view pinned to the view edges
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            // Content stack pinned to scroll view content area with padding
            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 20),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -20),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor, constant: 16),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor, constant: -16),

            // Stack view width constrained to match scroll view width
            contentStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor, constant: -32)
        ])
    }


    // MARK: - Data Management

    /// Populates the UI fields with existing data from the `game` object.
    private func populateData() {
        // Populate scores and information fields
        friendlyScoreField.text = "\(game.friendly_score)"
        opponentScoreField.text = "\(game.opponent_score)"
        infoTextView.text = game.info ?? ""
        
        // Set the initial status in the picker
        if let index = gameStatuses.firstIndex(of: currentStatus) {
            statusPicker.selectRow(index, inComponent: 0, animated: false)
        }

        // Fetch user objects for all players in the game
        guard team != nil else { return }
        FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: game.players, as: User.self) { [weak self] result in
            guard let self = self else { return }
            switch result {
            case .success(let users):
                DispatchQueue.main.async {
                    // Store all players for the picker
                    self.allGamePlayers = users
                    
                    // Filter for players who attended
                    let attendedPlayers = users.filter { self.game.attended.contains($0.id ?? "") }

                    // Update the attendance row to show *only* attended players
                    self.attendanceTeamRow.updatePlayers(attendedPlayers)
                    
                    // Set the selection state for those attended players
                    self.attendanceTeamRow.setSelectedPlayers(self.game.attended)
                    
                    // Set the list of players for the picker
                    self.attendanceTeamRow.availableFriends = self.allGamePlayers
                }
            case .failure(let error):
                print("Failed to fetch team players: \(error)")
            }
        }
    }


    // MARK: - Save

    /// Handles the save button tap event, validating input and attempting to save updates to the database.
    @objc private func didTapSave() {
        guard let gameID = game.id else { return }
        
        // Variables to hold the new values
        let newFriendlyScore = Int(friendlyScoreField.text ?? "0") ?? 0
        let newOpponentScore = Int(opponentScoreField.text ?? "0") ?? 0
        let newInfo = infoTextView.text
        let newAttendedIDs = Array(attendanceTeamRow.selectedPlayers)
        var newStatus = currentStatus
        
        // Dictionary to hold only the fields that have changed
        var updatedFields: [String: Any] = [:]

        // Check for score changes
        if newFriendlyScore != game.friendly_score {
            updatedFields["friendly_score"] = newFriendlyScore
            game.friendly_score = newFriendlyScore
        }
        if newOpponentScore != game.opponent_score {
            updatedFields["opponent_score"] = newOpponentScore
            game.opponent_score = newOpponentScore
        }

        // Check for info change
        if newInfo != game.info {
            updatedFields["info"] = newInfo
            game.info = newInfo
        }
        
        // Check for status change
        if newStatus == "Completed" {
            newStatus = "completed"
        } else if newStatus == "Ongoing" {
            newStatus = "ongoing"
        } else {
            newStatus = "scheduled"
        }
        
        if newStatus != game.status {
            updatedFields["status"] = newStatus
            game.status = newStatus
        }

        // Check for attendance change
        if Set(newAttendedIDs) != Set(game.attended) {
            updatedFields["attended"] = newAttendedIDs
            game.attended = newAttendedIDs
        }
        
        // If no fields changed, just exit and show success, or do nothing
        if updatedFields.isEmpty {
            showAlert(title: "Nothing to Save", message: "No changes detected.")
            return
        }

        // Save only the updated fields to Firestore
        FirestoreManager.shared.updateFields(
            in: "games",
            documentID: gameID,
            fields: updatedFields
        ) { [weak self] error in
            DispatchQueue.main.async {
                if let error = error {
                    print("Error updating game: \(error)")
                    self?.showAlert(title: "Error", message: "Could not update game.")
                } else {
                    self?.showAlert(title: "Success", message: "Game updated successfully!")
                }
            }
        }
    }


    // MARK: - Alert

    /// Presents a standard alert controller to the user.
    ///
    /// - Parameters:
    ///   - title: The title text for the alert.
    ///   - message: The message text for the alert.
    private func showAlert(title: String, message: String) {
        let ac = UIAlertController(title: title, message: message, preferredStyle: .alert)
        ac.addAction(UIAlertAction(title: "OK", style: .default))
        present(ac, animated: true)
    }
}

// MARK: - UIPickerView Delegate & Data Source
extension GameUpdateViewController: UIPickerViewDelegate, UIPickerViewDataSource {
    
    public func numberOfComponents(in pickerView: UIPickerView) -> Int {
        return 1
    }
    
    public func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
        return gameStatuses.count
    }
    
    public func pickerView(_ pickerView: UIPickerView, titleForRow row: Int, forComponent component: Int) -> String? {
        return gameStatuses[row]
    }
    
    public func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
        // Update the current status property when the user selects a new row
        currentStatus = gameStatuses[row]
    }
}

// MARK: - TeamRowViewDelegate
extension GameUpdateViewController: TeamRowViewDelegate {

    /// Handles the tap on the add player button, presenting the `FriendPickerViewController`.
    ///
    /// - Parameter availableFriends: The list of friends that should be available for selection.
    func didTapAddUser(availableFriends: [User]?) {
        let pickerVC = FriendPickerViewController()

        // Pass the list of all game players to the picker
        if let friends = availableFriends {
            pickerVC.overrideFriends = friends
        }

        // Pre-select users that are already selected in the TeamRowView
        pickerVC.selectedFriends = self.attendanceTeamRow.getSelectedUsers()

        // This closure is called when the user taps "Done" in the picker
        pickerVC.onUsersPicked = { [weak self] selectedUsers in
            guard let self = self else { return }

            // Update the attendance row to show the new selection
            self.attendanceTeamRow.updatePlayers(selectedUsers)
            
            // Update the selection state
            let selectedIDs = selectedUsers.compactMap { $0.id }
            self.attendanceTeamRow.setSelectedPlayers(selectedIDs)
        }

        // Present the friend picker
        if let topVC = self.parent {
            let nav = UINavigationController(rootViewController: pickerVC)
            topVC.present(nav, animated: true)
        }
    }

    /// Handles a tap on an individual player chip in the `TeamRowView`.
    ///
    /// - Parameter user: The `User` object that was tapped.
    func didSelectUser(_ user: User) {
        // A user chip was tapped, which should remove them from attendance.
        guard let userID = user.id else { return }
        
        self.attendanceTeamRow.selectedPlayers.remove(userID)
        self.attendanceTeamRow.players.removeAll { $0.id == userID }
        self.attendanceTeamRow.refresh()
    }
}
