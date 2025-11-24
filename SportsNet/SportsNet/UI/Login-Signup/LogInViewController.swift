//
//  LogInViewController.swift
//  SportsNet
//
//  Created by Rikki on 5/10/2025.
//

import UIKit

class LogInViewController: UIViewController {

    // MARK: - Class Attributes

    let authenticator: AuthManager = AuthManager()


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
    }


    // MARK: - Inputs

    @IBOutlet weak var emailTextField: UITextField!
    @IBOutlet weak var passwordTextField: UITextField!


    // MARK: - Helper Properties

    /// Determines if the view controller is currently being presented modally.
    private var isModal: Bool {
        if presentingViewController != nil {
            return true
        }
        if let nav = navigationController, nav.presentingViewController?.presentedViewController == nav {
            return true
        }
        if let tab = tabBarController, tab.presentingViewController is UITabBarController {
            return true
        }
        return false
    }


    // MARK: - Actions
    @IBAction func touchAboutPage(_ sender: Any) {
          let aboutVC = AboutViewController()
          aboutVC.title = "About SportsNet"
          let navController = UINavigationController(rootViewController: aboutVC)
          self.present(navController, animated: true)
    }
    
    
    /// Handles the user tapping the login button.
    ///
    /// Validates input fields and attempts to authenticate the user using `AuthManager`.
    /// On success, dismisses the view controller if modal or transitions to the main app view.
    /// On failure, displays an error alert.
    ///
    /// - Parameter sender: The object that triggered the action.
    @IBAction func pressLogin(_ sender: Any) {

        // Validate that the email field is not empty
        guard let email = emailTextField.text, !email.isEmpty else {
            // Display an alert for missing email
            let alert = UIAlertController(title: "Log In Error", message: "Please fill in email field", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Dismiss", style: .cancel, handler: nil))
            self.present(alert, animated: true)

            return
        }

        // Validate that the password field is not empty
        guard let password = passwordTextField.text, !password.isEmpty else {
            // Display an alert for missing password
            let alert = UIAlertController(title: "Log In Error", message: "Please fill in password field", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Dismiss", style: .cancel, handler: nil))
            self.present(alert, animated: true)

            return
        }

        // Attempt to log the user in with the provided credentials
        AuthManager.shared.loginUser(email: email, password: password) { success in
            DispatchQueue.main.async {
                if success {
                    // Login successful
                    if self.isModal {
                        // If presented modally, dismiss the login view
                        self.dismiss(animated: true, completion: nil)
                    } else {
                        // If not modal, transition to the main tab bar controller
                        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene, let window = scene.windows.first else {return}
                        let storyboard = UIStoryboard(name: "Main", bundle: nil)
                        let mainVC = storyboard.instantiateViewController(identifier: "TabBarController")
                        window.rootViewController = mainVC

                        // Apply a transition animation
                        UIView.transition(with: window, duration: 0.3, options: .transitionFlipFromRight, animations: nil)
                    }

                } else {
                    // Login failed, display error message
                    let alert = UIAlertController(title: "Log In Error", message: "Could not find account", preferredStyle: .alert)
                    alert.addAction(UIAlertAction(title: "Dismiss", style: .cancel, handler: nil))
                    self.present(alert, animated: true)

                    return
                }
            }
        }
    }
}
