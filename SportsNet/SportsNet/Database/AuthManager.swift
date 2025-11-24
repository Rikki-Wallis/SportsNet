//
//  AuthManager.swift
//  SportsNet
//
//  Created by Rikki on 5/10/2025.
//

import FirebaseAuth
import UIKit

public class AuthManager {

    public static let shared = AuthManager()
    public init() {}


    // MARK: - Public

    /// Authenticates and adds a new user to the Firestore database.
    ///
    /// - Parameters:
    ///   - userRequest: A struct containing the email, password, username, and handle for the new user.
    ///   - completion: A closure that returns a boolean indicating registration success and an optional error.
    public func registerUser(with userRequest: RegisterUserRequest, completion: @escaping (Bool, Error?) -> Void) {

        // Fetch user details from the request object
        let email = userRequest.email
        let password = userRequest.password
        let username = userRequest.username
        let handle = userRequest.handle

        // Create the user in Firebase Authentication
        Auth.auth().createUser(withEmail: email, password: password) {result, error in
            if let error = error {
                completion(false, error)
                return
            }

            guard let resultUser = result?.user else {
                completion(false, nil)
                return
            }

            // Create user document in Firestore after successful authentication
            FirestoreManager.shared.createUser(with: userRequest, userUID: resultUser.uid) { isRegistered, error in
                if let error = error {
                    completion(false, error)
                    return
                }

                completion(true, nil)
                return
            }
        }
    }


    /// Logs in an existing user using email and password authentication.
    ///
    /// - Parameters:
    ///   - email: The user's email address.
    ///   - password: The user's password.
    ///   - completion: A closure that returns a boolean indicating successful login.
    public func loginUser(email: String, password: String, completion: @escaping (Bool) -> Void) {
        print("Attempting login for email: \(email)")

        Auth.auth().signIn(withEmail: email, password: password) { authResult, error in
            DispatchQueue.main.async {
                if let error = error {
                    print("Firebase signIn error: \(error.localizedDescription)")
                    completion(false)
                    return
                }

                guard let user = authResult?.user else {
                    print("authResult.user is nil")
                    completion(false)
                    return
                }

                print("Firebase signIn success! UID: \(user.uid)")

                // Save UID locally
                UserDefaults.standard.set(user.uid, forKey: "currentUserID")

                // Verify Auth.currentUser
                if let currentUser = Auth.auth().currentUser {
                    print("Auth.currentUser UID: \(currentUser.uid)")
                } else {
                    print("Auth.currentUser is nil after login!")
                }

                completion(true)
            }
        }
    }


    /// Signs out the current user, clears local data, and resets the UI to the login screen.
    ///
    /// - Parameter completion: A closure that returns a boolean indicating if the logout and transition were successful.
    public func logOut(completion: @escaping (Bool) -> Void) {
        do {
            print("Logging out user...")
            try Auth.auth().signOut()

            // Clear local caches and stored identifiers
            print("Clearing local caches")
            StorageManager.shared.clearAllCache()
            UserDefaults.standard.removeObject(forKey: "currentUserID")
            UserDefaults.standard.removeObject(forKey: "rememberedEmail")
            UserDefaults.standard.synchronize()

            // Reset UI
            DispatchQueue.main.async {
                guard
                    let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                    let window = scene.windows.first
                else {
                    print("Could not get UIWindowScene")
                    completion(true)
                    return
                }

                print("Switching to login screen")
                let storyboard = UIStoryboard(name: "Main", bundle: nil)
                let loginVC = storyboard.instantiateViewController(identifier: "LogInViewController")

                // Transition to the login view controller
                UIView.transition(with: window, duration: 0.3, options: .transitionFlipFromLeft) {
                    window.rootViewController = loginVC
                } completion: { _ in
                    print("Logout complete, login screen shown")
                    completion(true)
                }
            }
        } catch {
            print("Error signing out: \(error.localizedDescription)")
            completion(false)
        }
    }
}
