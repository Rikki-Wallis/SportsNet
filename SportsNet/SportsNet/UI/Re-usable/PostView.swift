import UIKit
import FirebaseAuth

// MARK: - Delegate

/// Protocol for a view controller to interact with and manage the posting process of a `PostView`.
protocol PostViewDelegate: AnyObject {
    /// Checks if the current post data is valid and ready for submission.
    ///
    /// - Parameters:
    ///   - post: The base `Post` object to validate.
    ///   - completion: A closure that returns success with a confirmation message or an error.
    func checkReadyToPost(for post: Post, completion: @escaping (Result<String, Error>) -> Void)
    
    /// Adds specific data from the view to the base `Post` object.
    ///
    /// - Parameter post: The base `Post` object.
    /// - Returns: The updated `Post` object.
    func addData(for post: Post) -> Post
    
    /// Clears all input fields and resets the view state.
    func clearData()
    
    /// The button used to trigger the posting process.
    var postButton: UIButton {get}
    
    /// The dropdown control for selecting the sport related to the post.
    var sportDropDown: DropdownButton<Sport> {get}
}


// MARK: - Base Class

/// A base abstract class for different post type views.
/// Subclasses should override methods like `getStackElements()` to customize their content.
class PostView: UIView, PostViewDelegate {

    // MARK: - Class Attributes

    let postButton = UIButton(type: .system)
    let sportDropDown = DropdownButton<Sport>()


    // MARK: - Initialisation

    override init(frame: CGRect) {
        super.init(frame: frame)

        setupBaseView()
        setupLayout()
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Common Setup

    /// Configures the base visual appearance of the view and fetches the user's sports data for the dropdown.
    private func setupBaseView() {
        backgroundColor = .systemBackground
        translatesAutoresizingMaskIntoConstraints = false

        // Configure post button
        postButton.setTitle("Post", for: .normal)
        postButton.setTitleColor(.systemBackground, for: .normal)
        postButton.backgroundColor = .label
        postButton.layer.cornerRadius = 8
        postButton.clipsToBounds = true
        postButton.heightAnchor.constraint(equalToConstant: 44).isActive = true

        // Configure dropdown button with user's played sports
        let user = Auth.auth().currentUser
        guard let user = user else { return }

        // Fetch the user's played sport IDs
        FirestoreManager.shared.fetchField(for: Fetch.users, with: user.uid, fieldName: Fetch.played_sports, as: [String].self) { [weak self] sports, error in
            guard let self = self else { return }

            // Handle error in fetching sport IDs
            if let error = error {
                print("Error getching the field \(error)")
                return

            // Fetch the full Sport documents for the dropdown
            } else if let sports = sports {

                var playedSports: [Sport] = []
                let group = DispatchGroup()

                for sportID in sports {
                    group.enter()
                    FirestoreManager.shared.fetchDocument(from: Fetch.sports, with: sportID, as: Sport.self) { result in

                        switch result {
                        case .success(let sportData):
                            playedSports.append(sportData)

                        case .failure(let error):
                            print(sportID)
                            print("Could not find sport in data base: \(error)")
                        }
                        group.leave()
                    }
                }

                // Configure the dropdown once all sport data is fetched
                group.notify(queue: .main) {
                    self.sportDropDown.configure(title: "Sports", items: playedSports) { _ in }
                }
            }
        }
    }


    /// Configures the layout using a vertical stack view containing the elements returned by `getStackElements()`.
    private func setupLayout() {
        // Configure main stack
        let stack = UIStackView(arrangedSubviews: getStackElements())
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        // Add constraints
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),
        ])
    }


    // MARK: - PostViewDelegate Methods

    /// Returns the UI elements that will be placed inside the main vertical stack view.
    ///
    /// - Returns: An array of `UIView` objects. Must be overridden by subclasses.
    func getStackElements() -> [UIView] { return [] }


    /// Placeholder for validating the post data. Subclasses must override this to implement specific validation logic.
    ///
    /// - Parameters:
    ///   - post: The base `Post` object.
    ///   - completion: A closure that returns validation success or failure.
    func checkReadyToPost(for post: Post, completion: @escaping (Result<String, Error>) -> Void) { /* To be overridden by subclasses */ }


    /// Placeholder for adding specific data to the `Post` object. Subclasses must override this.
    ///
    /// - Parameter post: The base `Post` object.
    /// - Returns: The updated `Post` object.
    func addData(for post: Post) -> Post { return post }


    /// Clears the selection of the sport dropdown.
    func clearData() {
        sportDropDown.clearSelection(defaultTitle: "Sports")
    }
}


// MARK: - Custom Error Handling

/// Custom error type for handling specific validation failures during the posting process.
enum PostValidationError: LocalizedError {
    case custom(String)

    var errorDescription: String? {
        switch self {
        case .custom(let message):
            return message
        }
    }
}
