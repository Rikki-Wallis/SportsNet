import UIKit

class AboutViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        
        let textView = UITextView()
        textView.isEditable = false
        textView.text = """
        ABOUT THIS APP
        -----------------------
        This application was developed as part of the final assignment for FIT3178.

        It uses various external libraries, APIs, and tutorials that supported development.

        REFERENCES & ATTRIBUTIONS
        -----------------------
        Firebase Services:
        - Firestore: https://firebase.google.com/docs/firestore
        - Storage: https://firebase.google.com/docs/storage
        - Authentication: https://firebase.google.com/docs/auth

        YouTube Integration:
        - YouTube Data API v3: https://developers.google.com/youtube/v3
        - YouTube iOS Helper Library: https://github.com/youtube/youtube-ios-player-helper
        - Google Cloud Console:  https://console.cloud.google.com/

        Tutorials and Guides:
        - Swift 5: Build Instagram App by iOS Academy - https://www.youtube.com/watch?v=Yv62q3c3UxI&list=PL5PR3UyfTWvfhKNQkT3Wgq6QIIWRJyxM3&index=1
        - Build a Chat App With Swift & UIKit by Stream Developers - https://www.youtube.com/watch?v=034nqnwfv1c

        - ChatGPT (OpenAI) - used for debugging and Firebase Firestore decisions. Example queries
        include, 
            "How should I structure my post data in firestore"
            "Why is this view controller failing to show players"
            "How should I structure my singleton classes to make Firestore fetches more efficient" 

        Other Resources:
        - SwiftUI / UIKit Docs: https://developer.apple.com/documentation/

        Developed by Rikki Wallis © 2025
        """
        
        textView.font = UIFont.systemFont(ofSize: 16)
        textView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(textView)
        
        NSLayoutConstraint.activate([
            textView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            textView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            textView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            textView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
}
