//
//  EditClubViewController.swift
//  SportsNet
//
//  Created by Rikki on 7/11/2025.
//

import UIKit
import FirebaseAuth

final class EditClubViewController: UIViewController, UITableViewDataSource {

    // MARK: - UI

    private let tableView: UITableView = {
        let tableView = UITableView()
        tableView.register(FormTableViewCell.self, forCellReuseIdentifier: FormTableViewCell.identifier)
        return tableView
    }()


    // MARK: - Class Attributes

    private var models = [[EditProfileFormModel]]()
    private var selectedProfileImage: UIImage?
    fileprivate var club: Club?


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        tableView.dataSource = self
        view.addSubview(tableView)
        // Set the custom header view for profile photo
        tableView.tableHeaderView = createTableHeaderView()

        // Set up navigation bar buttons
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Save", style: .done, target: self, action: #selector(didTapSave))
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Cancel", style: .plain, target: self, action: #selector(didTapCancel))
    }


    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        tableView.frame = view.bounds
    }


    // MARK: - Configuration

    /// Loads the club data into the view controller and configures the form models.
    ///
    /// - Parameter club: The `Club` object to be edited.
    func loadClub(with club: Club) {
        self.club = club
        configureModels(with: club)
    }


    /// Creates the data structure for the form fields based on the club details.
    ///
    /// - Parameter club: The `Club` object providing initial values.
    private func configureModels(with club: Club) {
        // Section 0: Username, Bio
        let section1 = [
            EditProfileFormModel(label: "Username", placeholder: "Enter Username...", value: club.name),
            EditProfileFormModel(label: "Bio", placeholder: "Enter Bio...", value: club.description)
        ]

        self.models = [section1]
        self.tableView.reloadData()
    }


    // MARK: - TableView Data Source

    func numberOfSections(in tableView: UITableView) -> Int { models.count }


    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { models[section].count }


    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        return section == 1 ? "Private Information" : nil
    }


    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let model = models[indexPath.section][indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: FormTableViewCell.identifier, for: indexPath) as! FormTableViewCell
        cell.configure(with: model)
        cell.delegate = self
        return cell
    }


    // MARK: - Header

    /// Creates and configures the table view header containing the profile photo button.
    ///
    /// - Returns: A `UIView` used as the table view header.
    func createTableHeaderView() -> UIView {
        let header = UIView(frame: CGRect(x: 0, y: 0, width: view.frame.size.width, height: view.frame.size.height/4).integral)
        let size = header.frame.size.height / 1.5

        // Create and configure the profile photo button
        let profilePhotoButton = UIButton(frame: CGRect(x: (view.frame.size.width - size)/2, y: (header.frame.size.height - size)/2, width: size, height: size))
        header.addSubview(profilePhotoButton)
        profilePhotoButton.layer.masksToBounds = true
        profilePhotoButton.layer.cornerRadius = size / 2
        profilePhotoButton.addTarget(self, action: #selector(didTapProfilePhotoButton), for: .touchUpInside)
        profilePhotoButton.setBackgroundImage(UIImage(systemName: "person.circle"), for: .normal)
        profilePhotoButton.layer.borderWidth = 1
        profilePhotoButton.layer.borderColor = UIColor.secondarySystemBackground.cgColor
        profilePhotoButton.tintColor = .label

        // Load existing profile image if URL is available
        if let urlString = club?.profile_photo_url {
            StorageManager.shared.downloadImage(for: urlString) { result in
                switch result {
                case .success(let image):
                    profilePhotoButton.setBackgroundImage(image, for: .normal)
                case .failure(_):
                    profilePhotoButton.setBackgroundImage(UIImage(named: "person.circle.fill"), for: .normal)
                }
            }
        }

        return header
    }


    // MARK: - Actions

    /// Handles the Save button tap, validates input, updates the club model, and saves changes to Firestore.
    @objc private func didTapSave() {
        // Iterate through form models and update the club object
        for section in models {
            for model in section {
                guard let value = model.value,
                      !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                      value != model.placeholder else { continue }

                switch model.label {
                case "Username":
                    club?.name = value
                case "Bio":
                    club?.description = value
                default: break
                }
            }
        }

        guard let club = self.club, let clubID = club.id else {
            print("Club or club.id is nil")
            return
        }

        // Save the updated club object to Firestore
        FirestoreManager.shared.setDocument(to: Fetch.clubs, with: clubID, data: club) { error in
            if let error = error {
                print("Failed to save club: \(error.localizedDescription)")
            } else {
                print("Successfully saved club")
            }
        }

        // The club object and user object are the same type in this scenario, so saving to 'clubs' should suffice.
        // The following line seems redundant if 'club' is saved above, but is kept as per original logic structure.
        FirestoreManager.shared.setDocument(to: Fetch.clubs, with: clubID, data: club) { error in
            if let error = error {
                print("Failed to save user: \(error.localizedDescription)")
            } else {
                print("Successfully saved user")
            }
        }
        dismiss(animated: true)
    }


    /// Dismisses the view controller without saving changes.
    @objc private func didTapCancel() { dismiss(animated: true) }


    /// Presents an action sheet to select the source for a new profile picture.
    @objc private func didTapProfilePhotoButton() {
        let actionSheet = UIAlertController(title: "Profile Picture", message: "Change profile picture", preferredStyle: .actionSheet)
        actionSheet.addAction(UIAlertAction(title: "Take Photo", style: .default) { _ in
            self.presentImagePicker(sourceType: .camera)
        })
        actionSheet.addAction(UIAlertAction(title: "Choose from Library", style: .default) { _ in
            self.presentImagePicker(sourceType: .photoLibrary)
        })
        actionSheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        present(actionSheet, animated: true)
    }


    /// Presents the image picker controller with the specified source type.
    ///
    /// - Parameter sourceType: The source type for the image picker (e.g., camera, photo library).
    private func presentImagePicker(sourceType: UIImagePickerController.SourceType) {
        guard UIImagePickerController.isSourceTypeAvailable(sourceType) else { return }
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = self
        picker.allowsEditing = true
        present(picker, animated: true)
    }
}

// MARK: - UIImagePickerControllerDelegate

extension EditClubViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {

    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        picker.dismiss(animated: true)

        // Determine if an edited or original image was selected
        var selectedImage: UIImage?
        if let edited = info[.editedImage] as? UIImage { selectedImage = edited }
        else if let original = info[.originalImage] as? UIImage { selectedImage = original }
        guard let image = selectedImage else { return }

        // Update the header button's image
        if let header = tableView.tableHeaderView,
           let button = header.subviews.compactMap({ $0 as? UIButton }).first {
            button.setBackgroundImage(image, for: .normal)
        }

        guard let club = self.club, let clubID = club.id else {
            print("Club or club.id is nil")
            return
        }

        // Upload the new profile image to storage and update the URL in Firestore
        StorageManager.shared.uploadClubProfileImage(image, clubID: clubID) { result in
            switch result {
            case .success(let url):
                FirestoreManager.shared.updateFields(in: Fetch.clubs, documentID: clubID, fields: [Fetch.profile_photo_url: url.absoluteString])
            case .failure(let error):
                print("Failed to upload profile image: \(error)")
            }
        }
    }


    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }
}

// MARK: - FormTableViewDelegate

extension EditClubViewController: FormTableViewDelegate {

    /// Updates the corresponding model when a field's value changes in a cell.
    ///
    /// - Parameters:
    ///   - cell: The cell where the field was updated.
    ///   - updatedModel: The model containing the new value.
    func formTableViewCell(_ cell: FormTableViewCell, didUpdateField updatedModel: EditProfileFormModel) {
        guard let indexPath = tableView.indexPath(for: cell) else { return }
        models[indexPath.section][indexPath.row].value = updatedModel.value
    }
}
