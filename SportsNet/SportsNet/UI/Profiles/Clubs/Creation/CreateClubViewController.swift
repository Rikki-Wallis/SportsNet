//
//  CreateClubViewController.swift
//  SportsNet
//
//  Created by Rikki on 4/11/2025.
//

import UIKit
import FirebaseAuth

class CreateClubViewController: UIViewController {

    // MARK: - UI Components

    let usernameLabel = UILabel()
    let usernameTextField = UITextField()
    let handleLabel = UILabel()
    let handleTextField = UITextField()
    let descriptionLabel = UILabel()
    let descriptionTextView = UITextView()
    let photoLabel = UILabel()
    let photoImage = UIImageView()
    let sportPickerButton = UIButton(type: .system)
    let createButton = UIButton(type: .system)


    // MARK: - Properties

    var selectedSports: [Sport] = []


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Create A Club"
        setupUI()
        setupLayout()
        setupActions()
    }


    // MARK: - UI Setup

    private func setupUI() {
        // Set all UI components to use Auto Layout
        [usernameLabel, usernameTextField,
         handleLabel, handleTextField,
         descriptionLabel, descriptionTextView,
         photoLabel, photoImage,
         sportPickerButton, createButton].forEach {
            $0.translatesAutoresizingMaskIntoConstraints = false
        }

        // Set text content
        usernameLabel.text = "Give your Club a Username"
        usernameTextField.placeholder = "Display Name"
        handleLabel.text = "Give your Club a Handle"
        handleTextField.placeholder = "@handle"
        photoLabel.text = "Add a Profile Photo to Your Club"
        descriptionLabel.text = "Add a Description about Club"
        sportPickerButton.setTitle("Select the Clubs Sports", for: .normal)
        createButton.setTitle("Create Club", for: .normal)

        // Set colors
        usernameLabel.textColor = .label
        handleLabel.textColor = .label
        photoLabel.textColor = .label
        descriptionLabel.textColor = .label
        sportPickerButton.setTitleColor(.systemBackground, for: .normal)
        createButton.setTitleColor(.systemBackground, for: .normal)

        // Set fonts and alignment
        usernameLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        handleLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        photoLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        descriptionLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        photoLabel.textAlignment = .center

        // Set background color for buttons
        sportPickerButton.backgroundColor = .label
        createButton.backgroundColor = .label

        // Set common button properties
        [sportPickerButton, createButton].forEach {
            $0.heightAnchor.constraint(equalToConstant: 44).isActive = true
            $0.layer.cornerRadius = 8
            $0.clipsToBounds = true
        }

        // Configure description text view placeholder and appearance
        descriptionTextView.text = "Tell us a bit about yourself..."
        descriptionTextView.textColor = .lightGray
        descriptionTextView.font = .systemFont(ofSize: 16)
        descriptionTextView.layer.borderWidth = 1
        descriptionTextView.layer.borderColor = UIColor.lightGray.cgColor
        descriptionTextView.layer.cornerRadius = 8
        descriptionTextView.delegate = self

        // Configure photo image view appearance
        photoImage.image = UIImage(systemName: "person.crop.circle")
        photoImage.tintColor = .label
        photoImage.contentMode = .scaleAspectFill
        photoImage.layer.cornerRadius = 50
        photoImage.layer.masksToBounds = true
        photoImage.layer.borderWidth = 1
        photoImage.layer.borderColor = UIColor.lightGray.cgColor
        photoImage.heightAnchor.constraint(equalToConstant: 100).isActive = true
        photoImage.widthAnchor.constraint(equalToConstant: 100).isActive = true
    }


    private func setupLayout() {
        // Add all subviews to the main view
        view.addSubview(photoLabel)
        view.addSubview(photoImage)
        view.addSubview(usernameLabel)
        view.addSubview(usernameTextField)
        view.addSubview(handleLabel)
        view.addSubview(handleTextField)
        view.addSubview(descriptionLabel)
        view.addSubview(descriptionTextView)
        view.addSubview(sportPickerButton)
        view.addSubview(createButton)

        // Activate layout constraints
        NSLayoutConstraint.activate([
            photoLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            photoLabel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            photoLabel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),

            photoImage.topAnchor.constraint(equalTo: photoLabel.bottomAnchor, constant: 8),
            photoImage.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            usernameLabel.topAnchor.constraint(equalTo: photoImage.bottomAnchor, constant: 16),
            usernameLabel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            usernameLabel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),

            usernameTextField.topAnchor.constraint(equalTo: usernameLabel.bottomAnchor, constant: 8),
            usernameTextField.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            usernameTextField.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),

            handleLabel.topAnchor.constraint(equalTo: usernameTextField.bottomAnchor, constant: 16),
            handleLabel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            handleLabel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),

            handleTextField.topAnchor.constraint(equalTo: handleLabel.bottomAnchor, constant: 8),
            handleTextField.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            handleTextField.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),

            descriptionLabel.topAnchor.constraint(equalTo: handleTextField.bottomAnchor, constant: 16),
            descriptionLabel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            descriptionLabel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),

            descriptionTextView.topAnchor.constraint(equalTo: descriptionLabel.bottomAnchor, constant: 8),
            descriptionTextView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            descriptionTextView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            descriptionTextView.heightAnchor.constraint(equalToConstant: 100),

            sportPickerButton.topAnchor.constraint(equalTo: descriptionTextView.bottomAnchor, constant: 16),
            sportPickerButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            sportPickerButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),

            createButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -64),
            createButton.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            createButton.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
        ])
    }


    // MARK: - Actions

    private func setupActions() {
        // Set up tap gesture for profile photo selection
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(selectProfilePhoto))
        photoImage.isUserInteractionEnabled = true
        photoImage.addGestureRecognizer(tapGesture)

        // Set up button targets
        sportPickerButton.addTarget(self, action: #selector(openSportsSelection), for: .touchUpInside)
        createButton.addTarget(self, action: #selector(clickConfirm), for: .touchUpInside)
    }


    @objc private func selectProfilePhoto() {
        let picker = UIImagePickerController()
        picker.delegate = self
        picker.sourceType = .photoLibrary
        present(picker, animated: true)
    }


    @objc private func openSportsSelection() {
        let vc = SportsSelectionViewController()
        vc.selectedSports = selectedSports
        // Closure to update selectedSports when the selection view is dismissed
        vc.onSelectionComplete = { [weak self] selected in
            self?.selectedSports = selected
        }
        navigationController?.pushViewController(vc, animated: true)
    }


    // MARK: - Club Creation

    /// Validates all required club fields and initiates the club creation process.
    ///
    /// Checks for valid username, handle format, description presence, selected sports,
    /// current user authentication, and handle uniqueness before calling `createClubDocument`.
    @objc private func clickConfirm() {
        guard let username = usernameTextField.text, !username.isEmpty else {
            showAlert(title: "Missing Username", message: "Please enter a valid username.")
            return
        }

        guard let trimmedHandle = handleTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              trimmedHandle.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else {
            showAlert(title: "Invalid Handle", message: "Please enter a valid handle without spaces.")
            return
        }

        // Validate handle characters
        let allowedCharacterSet = CharacterSet.lowercaseLetters.union(.decimalDigits).union(CharacterSet(charactersIn: "_"))
        guard trimmedHandle.rangeOfCharacter(from: allowedCharacterSet.inverted) == nil else {
            showAlert(title: "Invalid Handle", message: "Handle can only include lowercase letters, numbers, and underscores.")
            return
        }

        let description = descriptionTextView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        if description.isEmpty || description == "Tell us a bit about yourself..." {
            showAlert(title: "Missing Description", message: "Please enter a description about your club.")
            return
        }

        guard !selectedSports.isEmpty else {
            showAlert(title: "No Sports Selected", message: "Please select at least one sport.")
            return
        }

        guard let currentUser = Auth.auth().currentUser else {
            showAlert(title: "Not Logged In", message: "Please log in to continue.")
            return
        }

        // Check handle uniqueness in Firestore
        FirestoreManager.shared.exists(in: Fetch.clubs, documentID: trimmedHandle) { [weak self] exists in
            guard let self = self else { return }
            if exists {
                self.showAlert(title: "Handle Taken", message: "Please choose another handle.")
                return
            }

            // Proceed if the handle is unique
            self.createClubDocument(username: username, handle: trimmedHandle, description: description, userID: currentUser.uid)
        }
    }


    /// Creates the club document in Firestore, uploads the profile image (if present),
    /// and updates the current user's owned clubs list.
    ///
    /// - Parameters:
    ///   - username: The display name of the club.
    ///   - handle: The unique handle of the club.
    ///   - description: The club's description.
    ///   - userID: The ID of the current authenticated user (owner).
    private func createClubDocument(username: String, handle: String, description: String, userID: String) {
        let group = DispatchGroup()
        group.enter()

        // Create initial club object
        var newClub = Club(id: nil, name: username, handle: handle, profile_photo_url: nil, owner_id: userID, managers_id: [], players: [userID], teams: [], description: descriptionTextView.text, played_sports: selectedSports.map {$0.id})

        // Add club document to Firestore
        FirestoreManager.shared.addDocument(to: Fetch.clubs, data: newClub) { result in
            switch result {
            case .success(let clubID):
                newClub.id = clubID

                // Upload profile image if one is selected
                if let image = self.photoImage.image {
                    StorageManager.shared.uploadClubProfileImage(image, clubID: clubID) { uploadResult in
                        switch uploadResult {
                        case .success(let url):
                            newClub.profile_photo_url = url.absoluteString
                            // Update the document with the photo URL and permanent ID
                            FirestoreManager.shared.updateFields(
                                in: Fetch.clubs,
                                documentID: clubID,
                                fields: [Fetch.profile_photo_url: newClub.profile_photo_url ?? "", Fetch.id: clubID]
                            ) { _ in }
                        case .failure(let error):
                            print("Failed to upload club image: \(error)")
                        }
                        group.leave()
                    }
                } else {
                    group.leave()
                }

            case .failure(let error):
                print("Error creating club document: \(error)")
                group.leave()
            }

            // After document and image processing are complete
            group.notify(queue: .main) {
                // Add the club ID to the user's owned clubs list
                FirestoreManager.shared.appendToArray(
                    in: Fetch.users,
                    documentID: userID,
                    field: Fetch.owned_clubs,
                    value: newClub.id
                ) { _ in
                    print("Club successfully created.")
                    self.clearData()
                    self.navigationController?.popViewController(animated: true)
                }
            }
        }
    }


    // MARK: - Helper Methods

    /// Displays a standard alert controller to the user on the main thread.
    ///
    /// - Parameters:
    ///   - title: The title of the alert.
    ///   - message: The message body of the alert.
    private func showAlert(title: String, message: String) {
        DispatchQueue.main.async {
            let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            self.present(alert, animated: true)
        }
    }


    /// Resets all input fields and properties after a successful club creation.
    private func clearData() {
        // Reset text fields
        usernameTextField.text = ""
        handleTextField.text = ""

        // Reset description text view to placeholder state
        descriptionTextView.text = "Tell us a bit about yourself..."
        descriptionTextView.textColor = .lightGray

        // Reset photo
        photoImage.image = UIImage(systemName: "person.crop.circle")
        photoImage.tintColor = .label

        // Reset selected sports
        selectedSports.removeAll()

        // Reset sports picker button title
        sportPickerButton.setTitle("Select the Clubs Sports", for: .normal)
    }
}

// MARK: - Extensions

extension CreateClubViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate, UITextViewDelegate {

    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        // Set the picked image to the photo image view
        if let image = info[.originalImage] as? UIImage {
            photoImage.image = image
        }
        picker.dismiss(animated: true)
    }


    func textViewDidBeginEditing(_ textView: UITextView) {
        // Clear placeholder text and set color when editing begins
        if textView.text == "Tell us a bit about yourself..." {
            textView.text = ""
            textView.textColor = .label
        }
    }


    func textViewDidEndEditing(_ textView: UITextView) {
        // Restore placeholder text if the user leaves the text view empty
        if textView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            textView.text = "Tell us a bit about yourself..."
            textView.textColor = .lightGray
        }
    }
}
