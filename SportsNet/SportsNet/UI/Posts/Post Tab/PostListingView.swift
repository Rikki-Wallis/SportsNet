import UIKit
import FirebaseAuth
import MapKit

class PostListingView: PostView {

    // MARK: - Class Attributes

    // Labels
    let titleLabel = UILabel()
    let captionLabel = UILabel()
    let dateTimeLabel = UILabel()
    let locationLabel = UILabel()

    // Buttons
    let userTypeDropDown = DropdownButton<UserType>()
    let clubDropDown = DropdownButton<Club>()
    let datePicker = UIDatePicker()
    private var initialDate: Date?
    let locationButton = LocationButton()

    // Text Fields
    let titleTextField = UITextField()
    let captionTextField = UITextField()


    // MARK: - Initialisation

    override init(frame: CGRect) {
        super.init(frame: frame)
        // Store the initial date to check if the user later made a selection
        initialDate = datePicker.date
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Configuration

    /// Returns the array of UI elements to be arranged in the main stack view for the Post Listing type.
    ///
    /// Configures the labels, text fields, date picker, and dropdowns before returning the arranged views.
    /// - Returns: An array of `UIView` objects for the stack view.
    override func getStackElements() -> [UIView] {

        let labels = [titleLabel, captionLabel, dateTimeLabel]
        let elements = [userTypeDropDown, clubDropDown, titleLabel, titleTextField, captionLabel, captionTextField, dateTimeLabel, datePicker, locationLabel, locationButton]

        // Set label text
        titleLabel.text = "Title"
        captionLabel.text = "Description"
        dateTimeLabel.text = "Date & Time"
        locationLabel.text = "Location"

        // Align labels to the left
        for label in labels {
            label.textAlignment = .left
        }

        // Add placeholders to text fields
        titleTextField.placeholder = "Enter a title for the listing"
        captionTextField.placeholder = "Enter a description of the listing"

        // Configure Date Picker appearance
        datePicker.contentHorizontalAlignment = .leading
        datePicker.setContentHuggingPriority(.required, for: .horizontal)

        // Configure User Type Drop Down
        let user = Auth.auth().currentUser
        guard let user = user else { return [] }

        var userTypeItems: [UserType] = []
        userTypeItems.append(UserType.athlete)
        userTypeItems.append(UserType.club)

        // Configure the user type dropdown with a selection handler
        self.userTypeDropDown.configure(title: "User Type", items: userTypeItems) { selectedType in
            // Load and configure club dropdown only if 'Club' type is selected
            if selectedType == .club {
                FirestoreManager.shared.fetchDocument(from: Fetch.users, with: user.uid, as: User.self) { result in
                    switch result {
                    case .success(let user):
                        // Combine owned and managed clubs
                        let managedClubs = (user.owned_clubs ?? []) + (user.managed_clubs ?? [])

                        // Fetch club data for the dropdown
                        FirestoreManager.shared.fetchDocuments(from: Fetch.clubs, withIDs: managedClubs, as: Club.self) { result in
                            switch result {
                            case .success(let clubs):
                                self.clubDropDown.configure(title: "Club", items: clubs) { _ in }
                            case .failure(let error):
                                print("Could not fetch clubs: \(error)")
                            }
                        }
                    case .failure(let error):
                        print("Could not fetch user: \(error)")
                    }
                }
            }
        }

        // Fetch managed teams (though this code currently doesn't configure a team dropdown, keeping the logic as is)
        FirestoreManager.shared.fetchField(for: Fetch.users, with: user.uid, fieldName: Fetch.teams_managed, as: [String].self) { teams, error in
            if let error = error {
                print("Error fetching the field \(error)")
                return
            } else if let teams = teams {
                var teamItems: [Team] = []
                let group = DispatchGroup()
                for teamID in teams {
                    group.enter()
                    FirestoreManager.shared.fetchDocument(from: Fetch.teams, with: teamID, as: Team.self) { result in
                        switch result {
                        case .success(let teamData):
                            teamItems.append(teamData)
                        case .failure(let error):
                            print("\(teamID)")
                            print("Could not find team in data base in PostListingView: \(error)")
                        }
                        group.leave()
                    }
                }
            }
        }

        // Turn off translatesAutoresizing for all elements
        for element in elements {
            element.translatesAutoresizingMaskIntoConstraints = false
        }

        // Create horizontal stack for sport, user type, and club dropdowns
        let sportUserStack = UIStackView(arrangedSubviews: [sportDropDown, userTypeDropDown, clubDropDown])
        sportUserStack.axis = .horizontal
        sportUserStack.spacing = 12
        sportUserStack.translatesAutoresizingMaskIntoConstraints = false

        // Create horizontal stack for Date/Time and Location labels
        let labelStack = UIStackView(arrangedSubviews: [dateTimeLabel, locationLabel])
        labelStack.axis = .horizontal
        labelStack.spacing = 12
        labelStack.translatesAutoresizingMaskIntoConstraints = false

        // Create horizontal stack for Date Picker and Location Button
        let elementStack = UIStackView(arrangedSubviews: [datePicker, locationButton])
        elementStack.axis = .horizontal
        elementStack.spacing = 12
        elementStack.translatesAutoresizingMaskIntoConstraints = false

        // Return the final arranged elements
        return [sportUserStack, titleLabel, titleTextField, captionLabel, captionTextField, labelStack, elementStack, postButton]
    }


    /// Checks if all required fields for a Post Listing are valid and ready to be submitted.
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

        // Check title content
        let title = titleTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines)
        if title == nil || title!.isEmpty {
            completion(.failure(PostValidationError.custom("Please give a title to the listing.")))
            return
        }

        // Check that datePicker has been changed from its initial value
        if initialDate == datePicker.date {
            completion(.failure(PostValidationError.custom("Please enter a valid date for the listing")))
            return
        }

        // Check user type and club selection
        let selectedUserType = userTypeDropDown.selectedItem
        let selectedClub = clubDropDown.selectedItem
        
        if selectedUserType == nil && selectedClub == nil {
            completion(.failure(PostValidationError.custom("Please select a user type or club")))
            return
        } else if selectedUserType == UserType.athlete && selectedClub != nil {
            completion(.failure(PostValidationError.custom("Cannot select a club if 'Athlete' is chosen as the user type")))
            return
        }

        // Check location selected
        if locationButton.selectedLocation == nil {
            completion(.failure(PostValidationError.custom("Please select a location.")))
            return
        }

        completion(.success("All required fields are valid"))
    }


    /// Adds the specific data collected in this view (title, caption, location, date, club, type) to the post object.
    ///
    /// - Parameter post: The base `Post` object to be updated.
    /// - Returns: The updated `Post` object.
    override func addData(for post: Post) -> Post {
        var updatedPost = post
        updatedPost.caption = captionTextField.text
        updatedPost.title = titleTextField.text
        updatedPost.location = locationButton.selectedLocation
        updatedPost.date = datePicker.date
        updatedPost.club = clubDropDown.selectedItem?.id
        updatedPost.accepted = []
        updatedPost.post_type = "listing"
        return updatedPost
    }


    /// Clears the input fields specific to the Post Listing view.
    override func clearData() {
        super.clearData()
        captionTextField.text = ""
        titleTextField.text = ""
        locationButton.resetLocation()
        clubDropDown.clearSelection(defaultTitle: "Team")
        userTypeDropDown.clearSelection(defaultTitle: "User Type")
        // Reset the date picker to its initial value if necessary, though it typically holds the current time
    }
}
