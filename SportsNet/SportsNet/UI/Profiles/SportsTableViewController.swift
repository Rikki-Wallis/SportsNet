//
//  SportsTableViewController.swift
//  SportsNet
//
//  Created by Rikki on 4/11/2025.
//

import UIKit
import FirebaseAuth
import FirebaseFirestore

class SportsTableViewController: UITableViewController {

    // MARK: - Class Attributes

    private var sports: [Sport] = []
    private var currentAuthUserID: String? {
        return Auth.auth().currentUser?.uid
    }
    private var club: Club?
    
    /// The user whose data is being displayed (either the logged-in user or another user).
    private var user: User?
    
    private var canEditVideos: Bool = false

    // MARK: - Computed Properties

    /// Gets the collection name (users or clubs) to modify based on the current context.
    private var activeCollection: String? {
        return self.club != nil ? Fetch.clubs : (self.user != nil ? Fetch.users : nil)
    }

    /// Gets the document ID (user ID or club ID) to modify based on the current context.
    private var activeDocumentID: String? {
        return self.club?.id ?? self.user?.id
    }

    /// Gets the current highlight dictionary from either the club or user object.
    private var activeHighlights: [String: String] {
        return self.club?.sport_id_to_highlight_url ?? self.user?.sport_id_to_highlight_url ?? [:]
    }


    // MARK: - Initializers

    /// Initializes the table view for a club profile or the *current* user's profile.
    ///
    /// - Parameters:
    ///   - sports: An array of `Sport` objects to display.
    ///   - club: An optional `Club` object. If `nil`, the controller will fetch the current user's data.
    init(sports: [Sport] = [], club: Club? = nil) {
        self.sports = sports
        self.club = club
        self.user = nil // Will be fetched in refreshSports
        super.init(style: .plain)
    }


    /// Initializes the table view for a *specific user's* profile.
    ///
    /// - Parameters:
    ///   - sports: An array of `Sport` objects to display.
    ///   - user: The `User` object whose sports and highlights are being viewed.
    init(sports: [Sport] = [], user: User) {
        self.sports = sports
        self.user = user // Set the user directly
        self.club = nil
        super.init(style: .plain)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        // Register cell for reuse and configure table view dimensions
        tableView.register(SportsTableViewCell.self, forCellReuseIdentifier: SportsTableViewCell.identifier)
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 100

        // Determine if the current user has permission to add/edit videos
        checkEditPermissions()
    }


    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Reload sports data whenever the view appears
        refreshSports()
    }


    // MARK: - Permissions

    /// Determines if the current authenticated user can edit the highlight videos.
    private func checkEditPermissions() {
        guard let currentAuthUserID = currentAuthUserID else {
            canEditVideos = false
            return
        }

        if let club = club {
            // Check if user is the club owner or a manager
            let isOwner = club.owner_id == currentAuthUserID
            let isManager = club.managers_id?.contains(currentAuthUserID) ?? false
            canEditVideos = isOwner || isManager
        } else if let user = user {
            // If it's a user profile, check if the viewed user IS the logged-in user
            canEditVideos = user.id == currentAuthUserID
        } else {
            // No club and no specific user passed in, so it's the logged-in user's profile
            canEditVideos = true
        }
    }


    // MARK: - Data Fetching

    /// Fetches the sports and associated highlight data from Firestore for the user or the club.
    private func refreshSports() {
        if let club = club {
            // Load the sports for the club
            let sportIDs = club.played_sports ?? []
            fetchSports(from: sportIDs)
            // Fetch the full club document to get the latest highlight URLs
            FirestoreManager.shared.fetchDocument(from: Fetch.clubs, with: club.id ?? "", as: Club.self) { [weak self] result in
                if case .success(let fetchedClub) = result {
                    self?.club = fetchedClub
                    self?.tableView.reloadData()
                }
            }
        } else if let user = user {
            // Load sports for the specific user passed during init
            let sportIDs = user.played_sports ?? []
            fetchSports(from: sportIDs)
        } else {
            // Load the current authenticated user's sports and highlight URLs
            guard let userID = currentAuthUserID else { return }
            FirestoreManager.shared.fetchDocument(from: Fetch.users, with: userID, as: User.self) { [weak self] result in
                switch result {
                case .success(let user):
                    self?.user = user
                    let sportIDs = user.played_sports ?? []
                    self?.fetchSports(from: sportIDs)
                case .failure(let error):
                    print("Error fetching user: \(error)")
                }
            }
        }
    }


    /// Helper function to fetch Sport documents from a list of IDs.
    ///
    /// - Parameter sportIDs: The array of sport IDs to fetch.
    private func fetchSports(from sportIDs: [String]) {
        FirestoreManager.shared.fetchDocuments(from: Fetch.sports, withIDs: sportIDs, as: Sport.self) { [weak self] result in
            switch result {
            case .success(let fetchedSports):
                // Sort sports alphabetically by display name and update UI
                let sortedSports = fetchedSports.sorted { $0.displayName < $1.displayName }
                DispatchQueue.main.async {
                    self?.sports = sortedSports
                    self?.tableView.reloadData()
                }
            case .failure(let error):
                print("Error fetching sports: \(error)")
            }
        }
    }


    // MARK: - TableView DataSource

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return sports.count
    }


    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: SportsTableViewCell.identifier, for: indexPath) as? SportsTableViewCell else {
            return UITableViewCell()
        }

        let sport = sports[indexPath.row]

        // Retrieve highlight URL from the activeHighlights (club or user)
        let highlightURL = activeHighlights[sport.id]

        cell.configure(with: sport, highlightURL: highlightURL, canEdit: canEditVideos)

        // Set up the action for when the "Add Video" button is tapped
        cell.onAddVideoTapped = { [weak self] in
            self?.showVideoSearchOrInput(for: sport, at: indexPath)
        }

        return cell
    }


    // MARK: - TableView Delegate

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let sport = sports[indexPath.row]
        print("Selected sport: \(sport.displayName)")
    }


    // MARK: - Video Management Flow

    /// Presents an action sheet allowing the user to choose between searching YouTube, pasting a URL, or removing an existing video.
    ///
    /// - Parameters:
    ///   - sport: The `Sport` model being edited.
    ///   - indexPath: The index path of the cell/row.
    private func showVideoSearchOrInput(for sport: Sport, at indexPath: IndexPath) {
        let alert = UIAlertController(
            title: "Add Highlight",
            message: "Choose how to add a highlight video for \(sport.displayName)",
            preferredStyle: .actionSheet
        )

        // Option 1: Search YouTube
        alert.addAction(UIAlertAction(title: "Search YouTube", style: .default) { [weak self] _ in
            self?.showYouTubeSearch(for: sport, at: indexPath)
        })

        // Option 2: Paste URL
        alert.addAction(UIAlertAction(title: "Paste YouTube URL", style: .default) { [weak self] _ in
            self?.showPasteURLAlert(for: sport, at: indexPath)
        })

        // Option 3: Remove video (if one exists for the active entity)
        if activeHighlights[sport.id] != nil {
            alert.addAction(UIAlertAction(title: "Remove Video", style: .destructive) { [weak self] _ in
                self?.removeVideo(for: sport, at: indexPath)
            })
        }

        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))

        // iPad support
        if let popover = alert.popoverPresentationController {
            popover.sourceView = tableView
            popover.sourceRect = tableView.rectForRow(at: indexPath)
        }

        present(alert, animated: true)
    }


    /// Presents the YouTube search view controller.
    ///
    /// - Parameters:
    ///   - sport: The sport associated with the video.
    ///   - indexPath: The index path of the cell to reload after selection.
    private func showYouTubeSearch(for sport: Sport, at indexPath: IndexPath) {
        let searchVC = YouTubeSearchViewController()
        searchVC.onVideoSelected = { [weak self] videoURL in
            self?.saveVideoURL(videoURL, for: sport, at: indexPath)
        }

        let navController = UINavigationController(rootViewController: searchVC)
        present(navController, animated: true)
    }


    /// Presents an alert with a text field for the user to manually paste a YouTube URL.
    ///
    /// - Parameters:
    ///   - sport: The sport associated with the video.
    ///   - indexPath: The index path of the cell to reload after saving.
    private func showPasteURLAlert(for sport: Sport, at indexPath: IndexPath) {
        let alert = UIAlertController(
            title: "Paste YouTube URL",
            message: "Enter a YouTube URL for \(sport.displayName)",
            preferredStyle: .alert
        )

        // Text field for URL input
        alert.addTextField { [weak self] textField in
            textField.placeholder = "https://youtube.com/watch?v=..."
            textField.keyboardType = .URL
            textField.autocapitalizationType = .none
            textField.autocorrectionType = .no

            // Pre-fill if video already exists
            if let existingURL = self?.activeHighlights[sport.id ?? ""] {
                textField.text = existingURL
            }
        }

        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))

        alert.addAction(UIAlertAction(title: "Save", style: .default) { [weak self] _ in
            guard let urlString = alert.textFields?.first?.text,
                  !urlString.trimmingCharacters(in: .whitespaces).isEmpty else {
                self?.showErrorAlert(message: "Please enter a valid YouTube URL")
                return
            }

            self?.saveVideoURL(urlString, for: sport, at: indexPath)
        })

        present(alert, animated: true)
    }


    // MARK: - CRUD Operations

    /// Saves the provided YouTube URL to the highlight dictionary in Firestore for the active user or club.
    ///
    /// - Parameters:
    ///   - urlString: The valid YouTube URL to save.
    ///   - sport: The sport associated with the video highlight.
    ///   - indexPath: The index path of the cell to reload upon successful saving.
    private func saveVideoURL(_ urlString: String, for sport: Sport, at indexPath: IndexPath) {
        // Validate YouTube URL
        guard isValidYouTubeURL(urlString) else {
            showErrorAlert(message: "Please enter a valid YouTube URL")
            return
        }

        // Get the collection and document ID for the active entity (club or user)
        guard let collection = activeCollection, let documentID = activeDocumentID else {
            showErrorAlert(message: "Invalid user or club data")
            return
        }

        print("Saving YouTube URL for \(sport.displayName) to \(collection)/\(documentID)")

        // Update local dictionary
        var updatedDictionary = activeHighlights
        updatedDictionary[sport.id] = urlString

        // Update Firestore
        FirestoreManager.shared.updateFields(
            in: collection,
            documentID: documentID,
            fields: ["sport_id_to_highlight_url": updatedDictionary]
        ) { [weak self] error in
            if let error = error {
                print("Error saving video URL: \(error)")
                DispatchQueue.main.async {
                    self?.showErrorAlert(message: "Failed to save video. Please try again.")
                }
            } else {
                print("Video URL saved successfully")

                // Update local object (club or user) after successful save
                if self?.club != nil {
                    self?.club?.sport_id_to_highlight_url = updatedDictionary
                } else {
                    self?.user?.sport_id_to_highlight_url = updatedDictionary
                }

                DispatchQueue.main.async {
                    self?.tableView.reloadRows(at: [indexPath], with: .automatic)

                    // Show success message
                    let successAlert = UIAlertController(
                        title: "Success",
                        message: "Highlight video added!",
                        preferredStyle: .alert
                    )
                    successAlert.addAction(UIAlertAction(title: "OK", style: .default))
                    self?.present(successAlert, animated: true)
                }
            }
        }
    }


    /// Removes the highlight video associated with the given sport from the active user's or club's Firestore data.
    ///
    /// - Parameters:
    ///   - sport: The sport whose video highlight should be removed.
    ///   - indexPath: The index path of the cell to reload upon successful removal.
    private func removeVideo(for sport: Sport, at indexPath: IndexPath) {
        // Get the collection and document ID for the active entity
        guard let collection = activeCollection, let documentID = activeDocumentID else {
            showErrorAlert(message: "Invalid user or club data")
            return
        }

        print("Removing video for \(sport.displayName) from \(collection)/\(documentID)")

        // Remove from local dictionary
        var updatedDictionary = activeHighlights
        updatedDictionary.removeValue(forKey: sport.id)

        // Update Firestore
        FirestoreManager.shared.updateFields(
            in: collection,
            documentID: documentID,
            fields: ["sport_id_to_highlight_url": updatedDictionary]
        ) { [weak self] error in
            if let error = error {
                print("Error removing video: \(error)")
                DispatchQueue.main.async {
                    self?.showErrorAlert(message: "Failed to remove video")
                }
            } else {
                print("Video removed successfully")

                // Update local object
                if self?.club != nil {
                    self?.club?.sport_id_to_highlight_url = updatedDictionary
                } else {
                    self?.user?.sport_id_to_highlight_url = updatedDictionary
                }

                DispatchQueue.main.async {
                    self?.tableView.reloadRows(at: [indexPath], with: .automatic)
                }
            }
        }
    }


    // MARK: - Validation and Alerts

    /// Checks if the provided string contains a common YouTube URL pattern.
    ///
    /// - Parameter urlString: The URL string to validate.
    /// - Returns: `true` if a YouTube pattern is found, `false` otherwise.
    private func isValidYouTubeURL(_ urlString: String) -> Bool {
        let youtubePatterns = [
            "youtube.com/watch",
            "youtu.be/",
            "youtube.com/embed/"
        ]

        return youtubePatterns.contains { urlString.lowercased().contains($0) }
    }


    /// Presents a standard error alert to the user.
    ///
    /// - Parameter message: The message to display in the alert body.
    private func showErrorAlert(message: String) {
        let alert = UIAlertController(
            title: "Error",
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
