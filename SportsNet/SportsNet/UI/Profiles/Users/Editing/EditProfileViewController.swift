import UIKit
import FirebaseAuth

final class EditProfileViewController: UIViewController, UITableViewDataSource {

    // MARK: - UI Components

    private let tableView: UITableView = {
        let tableView = UITableView()
        tableView.register(FormTableViewCell.self, forCellReuseIdentifier: FormTableViewCell.identifier)
        return tableView
    }()


    // MARK: - Class Attributes

    private var models = [[EditProfileFormModel]]()
    private var selectedProfileImage: UIImage?
    private var currentUser: User?


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        tableView.dataSource = self
        view.addSubview(tableView)
        // Set the table header view for the profile picture section
        tableView.tableHeaderView = createTableHeaderView()

        // Configure navigation bar buttons
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Save", style: .done, target: self, action: #selector(didTapSave))
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Cancel", style: .plain, target: self, action: #selector(didTapCancel))

        fetchCurrentUser()
    }


    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        tableView.frame = view.bounds
    }


    // MARK: - Data Fetching

    /// Fetches the current user's profile data from Firestore and updates the UI models.
    private func fetchCurrentUser() {
        guard let authUser = Auth.auth().currentUser else { return }
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: authUser.uid, as: User.self) { result in
            switch result {
            case .success(let user):
                self.currentUser = user
                self.configureModels(with: user)
            case .failure(let error):
                print("Failed to fetch user: \(error.localizedDescription)")
            }
        }
    }


    /// Creates the data models for the table view based on the current user's details.
    ///
    /// - Parameter user: The `User` object containing profile information.
    private func configureModels(with user: User) {
        // Section 0: Username, Bio
        let section1 = [
            EditProfileFormModel(label: "Username", placeholder: "Enter Username...", value: user.username),
            EditProfileFormModel(label: "Bio", placeholder: "Enter Bio...", value: user.description)
        ]

        // Section 1: Email
        let section2 = [
            EditProfileFormModel(label: "Email", placeholder: "Enter Email...", value: user.email)
        ]

        self.models = [section1, section2]
        self.tableView.reloadData()
    }


    // MARK: - Table View Header

    /// Creates the header view for the table containing the profile photo button.
    ///
    /// - Returns: A `UIView` configured as the table header.
    func createTableHeaderView() -> UIView {
        let header = UIView(frame: CGRect(x: 0, y: 0, width: view.frame.size.width, height: view.frame.size.height/4).integral)
        let size = header.frame.size.height / 1.5

        // Configure and position the profile photo button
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
        if let urlString = currentUser?.profile_photo_url,
            let url = URL(string: urlString),
            let data = try? Data(contentsOf: url),
            let image = UIImage(data: data) {
            profilePhotoButton.setBackgroundImage(image, for: .normal)
        }

        return header
    }


    // MARK: - Actions

    /// Handles the "Save" button tap, validating fields, updating the user object, and saving changes to Firestore.
    @objc private func didTapSave() {
        guard var user = currentUser, let authUser = Auth.auth().currentUser else { return }

        // Iterate through all form models to update user details
        for section in models {
            for model in section {
                guard let value = model.value,
                    !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                    value != model.placeholder else { continue }

                // Map updated field values to the user object
                switch model.label {
                case "Username":
                    user.username = value
                case "Bio":
                    user.description = value
                case "Email":
                    user.email = value
                default: break
                }
            }
        }

        // Save the updated user object to Firestore
        FirestoreManager.shared.setDocument(to: Fetch.users, with: authUser.uid, data: user) { error in
            if let error = error {
                print("Failed to save user: \(error.localizedDescription)")
            } else {
                print("Successfully saved user")
            }
        }
        dismiss(animated: true)
    }


    /// Handles the "Cancel" button tap by dismissing the view controller.
    @objc private func didTapCancel() { dismiss(animated: true) }


    /// Presents an action sheet to allow the user to select a source for changing the profile picture (Camera or Library).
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


    /// Configures and presents a `UIImagePickerController` for selecting or taking a photo.
    ///
    /// - Parameter sourceType: The source type for the image picker (e.g., `.camera` or `.photoLibrary`).
    private func presentImagePicker(sourceType: UIImagePickerController.SourceType) {
        guard UIImagePickerController.isSourceTypeAvailable(sourceType) else { return }
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = self
        picker.allowsEditing = true
        present(picker, animated: true)
    }


    // MARK: - Table View Data Source

    func numberOfSections(in tableView: UITableView) -> Int { models.count }


    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { models[section].count }


    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        // Set the header title for the private information section
        return section == 1 ? "Private Information" : nil
    }


    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let model = models[indexPath.section][indexPath.row]
        let cell = tableView.dequeueReusableCell(withIdentifier: FormTableViewCell.identifier, for: indexPath) as! FormTableViewCell
        cell.configure(with: model)
        cell.delegate = self
        return cell
    }
}


// MARK: - UIImagePickerControllerDelegate

extension EditProfileViewController: UIImagePickerControllerDelegate, UINavigationControllerDelegate {

    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
        picker.dismiss(animated: true)

        guard let authUser = Auth.auth().currentUser else { return }
        var selectedImage: UIImage?

        // Retrieve the selected image, preferring the edited version
        if let edited = info[.editedImage] as? UIImage { selectedImage = edited }
        else if let original = info[.originalImage] as? UIImage { selectedImage = original }
        guard let image = selectedImage else { return }

        // Update the profile button image in the header view immediately
        if let header = tableView.tableHeaderView,
            let button = header.subviews.compactMap({ $0 as? UIButton }).first {
            button.setBackgroundImage(image, for: .normal)
        }

        // Upload the new profile image to storage and update the URL in Firestore
        StorageManager.shared.uploadProfileImage(image, userID: authUser.uid) { result in
            switch result {
            case .success(let url):
                // Update the profile photo URL in the user's Firestore document
                FirestoreManager.shared.updateFields(in: Fetch.users, documentID: authUser.uid, fields: [Fetch.profile_photo_url: url.absoluteString])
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

extension EditProfileViewController: FormTableViewDelegate {

    /// Delegate method called when a form field value is updated within a cell.
    ///
    /// - Parameters:
    ///   - cell: The `FormTableViewCell` that triggered the update.
    ///   - updatedModel: The `EditProfileFormModel` containing the new value.
    func formTableViewCell(_ cell: FormTableViewCell, didUpdateField updatedModel: EditProfileFormModel) {
        guard let indexPath = tableView.indexPath(for: cell) else { return }
        // Update the corresponding model in the view controller's data source
        models[indexPath.section][indexPath.row].value = updatedModel.value
    }
}


// MARK: - Form Model

struct EditProfileFormModel {
    let label: String
    let placeholder: String
    var value: String?
}
