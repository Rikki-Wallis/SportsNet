//
//  RegisterViewController.swift
//  SportsNet
//
//  Created by Rikki on 5/10/2025.
//

import UIKit

class RegisterViewController: UIViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate {

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
    }


    // MARK: - Inputs

    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var passwordTextField: UITextField!
    @IBOutlet weak var handleTextField: UITextField!
    @IBOutlet weak var usernameTextField: UITextField!


    // MARK: - Actions

    /// Handles the user tapping the sign up button.
    ///
    /// Validates all required input fields, checks if the chosen handle is unique and valid,
    /// and then attempts to register a new user account. On successful registration, it dismisses the view.
    ///
    /// - Parameter sender: The object that triggered the action.
    @IBAction func pressSignUp(_ sender: Any) {

        // Validate that the email field is not empty
        guard let email = emailTextField.text, !email.isEmpty else {
            // Display an alert for missing email
            let alert = UIAlertController(title: "Sign Up Error", message: "Please fill in email field", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Dismiss", style: .cancel, handler: nil))
            self.present(alert, animated: true)

            return
        }

        // Validate that the password field is not empty
        guard let password = passwordTextField.text, !password.isEmpty else {
            // Display an alert for missing password
            let alert = UIAlertController(title: "Sign Up Error", message: "Please fill in password field", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Dismiss", style: .cancel, handler: nil))
            self.present(alert, animated: true)

            return
        }

        // Validate that the handle field is not empty
        guard let handle = handleTextField.text, !handle.isEmpty else {
            // Display an alert for missing handle
            let alert = UIAlertController(title: "Sign Up Error", message: "Please fill in handle field", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Dismiss", style: .cancel, handler: nil))
            self.present(alert, animated: true)

            return
        }

        // Validate that the username field is not empty
        guard let username = usernameTextField.text, !username.isEmpty else {
            // Display an alert for missing username
            let alert = UIAlertController(title: "Sign Up Error", message: "Please fill in username field", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Dismiss", style: .cancel, handler: nil))
            self.present(alert, animated: true)

            return
        }

        // Check if the handle format is valid (no spaces, only lowercase letters, numbers, or underscores)
        let trimmedHandle = handle.trimmingCharacters(in: .whitespacesAndNewlines)
        let handleCharacterSet = CharacterSet(charactersIn: trimmedHandle)
        let allowedCharacterSet = CharacterSet.lowercaseLetters.union(CharacterSet.decimalDigits).union(CharacterSet(charactersIn: "_"))

        guard trimmedHandle.rangeOfCharacter(from: CharacterSet.whitespacesAndNewlines) == nil,
              trimmedHandle.rangeOfCharacter(from: allowedCharacterSet.inverted) == nil else {
            let alert = UIAlertController(title: "Sign Up Error", message: "Handle can only contain lowercase letters, numbers, or underscores, and no spaces.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Dismiss", style: .cancel))
            self.present(alert, animated: true)
            return
        }

        // Verify that the handle is unique
        FirestoreManager.shared.fetchDocumentsWhere(from: Fetch.users, field: Fetch.handle, isEqualTo: trimmedHandle, as: User.self) { result in
            switch result {
            case .success(let users):
                if !users.isEmpty {
                    let alert = UIAlertController(title: "Sign Up Error", message: "Handle is not unique", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "Dismiss", style: .cancel))
                    self.present(alert, animated: true)
                    return
                }

            case .failure(_):
                let _ : String?
            }
        }

        // If validation passed, register the new user
        let userRequest = RegisterUserRequest(username: username, handle: handle, email: email, password: password)
        AuthManager.shared.registerUser(with: userRequest) { wasRegistered, error in
            if let error = error {
                print("Encountered error in registering new user: \(error)")
                let alert = UIAlertController(title: "Sign Up Error", message: "Could not create an account", preferredStyle: .alert)
                alert.addAction(UIAlertAction(title: "Dismiss", style: .cancel, handler: nil))
                self.present(alert, animated: true)
                return

            } else {
                // Registration successful, dismiss the view
                self.dismiss(animated: true, completion: nil)
            }

        }
    }
}
