//
//  AddDetailsViewController.swift
//  SportsNet
//
//  Created by Rikki on 2/11/2025.
//

import UIKit
import FirebaseAuth

class AddDetailsViewController: UIViewController {

    // MARK: - UI Components
    private let profileImageView = UIImageView()
    private let descriptionLabel = UILabel()
    private let descriptionTextView = UITextView()
    private let photoLabel = UILabel()
    private let selectSportsButton = UIButton()
    private let screenDescription = UILabel()
    private let completeButton = UIButton()

    // MARK: - Class Variables
    private var selectedSports: [Sport] = []

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Profile Setup"
        view.backgroundColor = .systemBackground

        configureUI()
        setupViews()
        setupActions()
    }


    // MARK: - Configuration

    /// Configures the visual properties and initial state of all UI elements.
    private func configureUI() {
        // Configure instructional description label
        screenDescription.textColor = .label
        screenDescription.text = "You haven't set up your profile! Add some details about yourself so you can enjoy the full experience of SportsNet."
        screenDescription.numberOfLines = 0
        screenDescription.lineBreakMode = .byWordWrapping
        screenDescription.translatesAutoresizingMaskIntoConstraints = false
        screenDescription.textAlignment = .center

        // Configure photo prompt label
        photoLabel.textColor = .label
        photoLabel.text = "Add a Profile Photo"
        photoLabel.translatesAutoresizingMaskIntoConstraints = false
        photoLabel.font = UIFont.systemFont(ofSize: 16, weight: .semibold)

        // Configure description label
        descriptionLabel.textColor = .label
        descriptionLabel.text = "Add a Description to your Profile"
        descriptionLabel.translatesAutoresizingMaskIntoConstraints = false
        descriptionLabel.font = UIFont.systemFont(ofSize: 16, weight: .semibold)

        // Configure profile image view
        profileImageView.image = UIImage(systemName: "person.crop.circle")
        profileImageView.tintColor = .label
        profileImageView.contentMode = .scaleAspectFill
        profileImageView.layer.cornerRadius = 60
        profileImageView.layer.masksToBounds = true
        profileImageView.layer.borderWidth = 1
        profileImageView.layer.borderColor = UIColor.lightGray.cgColor
        profileImageView.translatesAutoresizingMaskIntoConstraints = false


        // Configure description text view
        descriptionTextView.text = "Tell us a bit about yourself..."
        descriptionTextView.textColor = .lightGray
        descriptionTextView.font = .systemFont(ofSize: 16)
        descriptionTextView.layer.borderWidth = 1
        descriptionTextView.layer.borderColor = UIColor.lightGray.cgColor
        descriptionTextView.layer.cornerRadius = 8
        descriptionTextView.translatesAutoresizingMaskIntoConstraints = false
        descriptionTextView.delegate = self

        // Configure select sports button
        selectSportsButton.setTitle("Select The Sports You Play!", for: .normal)
        selectSportsButton.setTitleColor(.white, for: .normal)
        selectSportsButton.backgroundColor = .label
        selectSportsButton.layer.cornerRadius = 8
        selectSportsButton.translatesAutoresizingMaskIntoConstraints = false

        // Configure complete button
        completeButton.setTitle("Confirm", for: .normal)
        completeButton.setTitleColor(.systemBackground, for: .normal)
        completeButton.backgroundColor = .label
        completeButton.layer.cornerRadius = 8
        completeButton.translatesAutoresizingMaskIntoConstraints = false

    }


    /// Adds all configured UI elements to the view and sets up their Auto Layout constraints.
    private func setupViews() {
        view.addSubview(screenDescription)
        view.addSubview(photoLabel)
        view.addSubview(profileImageView)
        view.addSubview(descriptionLabel)
        view.addSubview(descriptionTextView)
        view.addSubview(selectSportsButton)
        view.addSubview(completeButton)

        // Apply constraints for layout
        NSLayoutConstraint.activate([
            // Screen description
            screenDescription.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            screenDescription.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            screenDescription.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            // Profile image label
            photoLabel.topAnchor.constraint(equalTo: screenDescription.bottomAnchor, constant: 16),
            photoLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            photoLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            // Profile image
            profileImageView.topAnchor.constraint(equalTo: photoLabel.bottomAnchor, constant: 16),
            profileImageView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            profileImageView.heightAnchor.constraint(equalToConstant: 120),
            profileImageView.widthAnchor.constraint(equalToConstant: 120),

            // Description label
            descriptionLabel.topAnchor.constraint(equalTo: profileImageView.bottomAnchor, constant: 20),
            descriptionLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            descriptionLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            // Description text
            descriptionTextView.topAnchor.constraint(equalTo: descriptionLabel.bottomAnchor, constant: 8),
            descriptionTextView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            descriptionTextView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            descriptionTextView.heightAnchor.constraint(equalToConstant: 100),

            // Select sports button
            selectSportsButton.topAnchor.constraint(equalTo: descriptionTextView.bottomAnchor, constant: 20),
            selectSportsButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            selectSportsButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            selectSportsButton.heightAnchor.constraint(equalToConstant: 44),

            // Complete button
            completeButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            completeButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            completeButton.heightAnchor.constraint(equalToConstant: 44),
            completeButton.bottomAnchor.constraint(lessThanOrEqualTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20)
        ])
    }


    /// Sets up target-action handlers for interactive UI components.
    private func setupActions() {
        // Enable photo selection on image view tap
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(selectProfilePhoto))
        profileImageView.isUserInteractionEnabled = true
        profileImageView.addGestureRecognizer(tapGesture)

        // Add targets for buttons
        selectSportsButton.addTarget(self, action: #selector(openSportsSelection), for: .touchUpInside)

        completeButton.addTarget(self, action: #selector(clickConfirm), for: .touchUpInside)
    }


    // MARK: - Actions

    /// Presents the image picker to allow the user to select a profile photo from the photo library.
    @objc private func selectProfilePhoto() {
        let picker = UIImagePickerController()
        picker.delegate = self
        picker.sourceType = .photoLibrary
        present(picker, animated: true)
    }


    /// Navigates to the `SportsSelectionViewController` to let the user select their played sports.
    @objc private func openSportsSelection() {
        let vc = SportsSelectionViewController()
        vc.selectedSports = selectedSports
        // Closure to receive the selected sports list upon completion
        vc.onSelectionComplete = { [weak self] selected in
            self?.selectedSports = selected
        }
        navigationController?.pushViewController(vc, animated: true)
    }


    /// Handles the confirmation process by validating input, uploading the photo (if changed), and saving user details to Firestore.
    @objc private func clickConfirm() {
        // Validate description
        let trimmedDescription = descriptionTextView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedDescription.isEmpty || trimmedDescription == "Tell us a bit about yourself..." {
            showAlert(title: "Missing Description", message: "Please enter a description about yourself.")
            return
        }

        // Validate selected sports
        if selectedSports.isEmpty {
            showAlert(title: "No Sports Selected", message: "Please select at least one sport you play.")
            return
        }

        // Get current authenticated user
        guard let currentAuthUser = Auth.auth().currentUser else {
            showAlert(title: "Not Logged In", message: "Please log in to continue.")
            return
        }

        var photoURL: String? = nil

        // Function to save user data to Firestore
        func saveUserData() {
            // Fetch the existing user document
            FirestoreManager.shared.fetchDocument(from: Fetch.users, with: currentAuthUser.uid, as: User.self) { result in
                switch result {
                case .success(var userDetails):
                    // Update user details with new profile data
                    userDetails.profile_photo_url = photoURL
                    userDetails.played_sports = self.selectedSports.map {$0.id}
                    userDetails.description = trimmedDescription
                    userDetails.followers = []
                    userDetails.following = []
                    userDetails.chat_ids = []
                    userDetails.posts = []
                    userDetails.feed = []

                    // Save the updated user data back to Firestore
                    FirestoreManager.shared.setDocument(to: Fetch.users, with: currentAuthUser.uid, data: userDetails) {_ in
                        // Dismiss the view controller after save is complete
                        DispatchQueue.main.async {
                            self.dismiss(animated: true)
                        }
                    }

                case .failure(let error):
                    print("Error fetching user: \(error)")
                    self.showAlert(title: "Error", message: "Could not fetch user data.")
                }
            }
        }

        // Check if the profile image was changed from the default placeholder
        if let photoImage = profileImageView.image, photoImage != UIImage(systemName: "person.crop.circle") {
            // Upload the new profile photo
            StorageManager.shared.uploadProfileImage(photoImage, userID: currentAuthUser.uid) { result in
                switch result {
                case .success(let url):
                    photoURL = url.absoluteString
                case .failure(let error):
                    print("Error uploading photo: \(error)")
                    self.showAlert(title: "Upload Error", message: "Could not upload profile photo. Please try again.")
                }
                // Save other user data regardless of photo upload success/failure
                saveUserData()
            }
        } else {
            // No photo change, proceed directly to saving user data
            saveUserData()
        }
    }


    // MARK: - Helper

    /// Displays an alert controller with the given title and message on the main thread.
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
}


// MARK: - Extensions

extension AddDetailsViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate, UITextViewDelegate {

    // MARK: - UIImagePickerControllerDelegate

    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        // Set the selected image to the profile image view
        if let image = info[.originalImage] as? UIImage {
            profileImageView.image = image
        }
        picker.dismiss(animated: true)
    }


    // MARK: - UITextViewDelegate

    func textViewDidBeginEditing(_ textView: UITextView) {
        // Clear placeholder text and change color when editing begins
        if textView.text == "Tell us a bit about yourself..." {
            textView.text = ""
            textView.textColor = .label
        }
    }


    func textViewDidEndEditing(_ textView: UITextView) {
        // Restore placeholder text and color if the text view is empty after editing
        if textView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            textView.text = "Tell us a bit about yourself..."
            textView.textColor = .lightGray
        }
    }
}
