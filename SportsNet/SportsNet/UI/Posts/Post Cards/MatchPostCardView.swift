//
//  MatchPostCardView.swift
//  SportsNet
//
//  Created by Rikki on 16/10/2025.
//

import UIKit
import Foundation

class MatchPostCardView: PostCardView {

    // MARK: - Class Attributes

    let playedWithLabel = UILabel()
    let scoreLabel = UILabel()
    let playerCell = UserCellView()
    let opponentCell = UserCellView()


    // MARK: - Configuration

    /// Configures the card view specifically for a match post, displaying the outcome, score, and participants.
    ///
    /// - Parameter post: The `Post` data object to configure the view with.
    override func configureWithPost(_ post: Post) {
        super.configureWithPost(post)

        var sportName: String?
        let group = DispatchGroup()
        group.enter()

        // Asynchronously fetch the name of the sport
        FirestoreManager.shared.fetchField(for: Fetch.sports, with: post.sport_id, fieldName: Fetch.name, as: String.self) { result, error in
            if let error = error {
                print("Error occured fetching sport in MatchPostCard: \(error)")
                return
            } else if let result = result {
                sportName = result
            } else {
                print("Could not find result for sport in MatchPostCard")
                return
            }
            group.leave()
        }

        // Once the sport name is fetched, set up the outcome label
        group.notify(queue: .main) {
            self.playedWithLabel.font = UIFont.boldSystemFont(ofSize: 20)
            self.playedWithLabel.textColor = .systemBackground
            self.playedWithLabel.textAlignment = .center

            // Determine if the post creator won or lost
            guard var result = post.winner else {return}
            if result == "You" {
                result = "Won"
            } else {
                result = "Lost"
            }

            self.playedWithLabel.text = "\(result) A \(sportName ?? "") Match"
        }

        // Configure Score label
        scoreLabel.text = post.score
        scoreLabel.textColor = .systemBackground
        scoreLabel.font = UIFont.boldSystemFont(ofSize: 20)
        scoreLabel.textAlignment = .center
        scoreLabel.translatesAutoresizingMaskIntoConstraints = false

        // Fetch user data for the post creator (player)
        var user: User?
        group.enter()
        FirestoreManager.shared.fetchDocument(from: Fetch.users, with: post.user_id, as: User.self) { userData in
            switch userData {
            case .success(let userData):
                user = userData
            case .failure(let error):
                print("Failed to fetch user data in MatchPostCard: \(error)")
                return
            }
            group.leave()
        }

        // Configure the player cell after fetching user data
        group.notify(queue: .main) {
            if let user = user {
                self.playerCell.configure(with: user, displayHandle: true, handleColor: .systemBackground)
                self.playerCell.translatesAutoresizingMaskIntoConstraints = false
            }
        }

        // Fetch opponent user data and configure opponent cell
        if let players = post.players {
            FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: players, as: User.self) {result in
                switch result {
                case .success(let users):
                    // Assuming 'players' array only contains one opponent for a single-opponent match
                    self.opponentCell.configure(with: users[0], displayHandle: true, handleColor: .systemBackground)
                    self.opponentCell.translatesAutoresizingMaskIntoConstraints = false
                case .failure(let error):
                    print("Error: \(error)")
                }
            }
        }

        // Clear previous content before adding new elements
        contentContainer.subviews.forEach { $0.removeFromSuperview() }

        // Horizontal stack for player vs. score vs. opponent
        let matchStack = UIStackView(arrangedSubviews: [playerCell, scoreLabel, opponentCell])
        matchStack.axis = .horizontal
        matchStack.spacing = 8
        matchStack.translatesAutoresizingMaskIntoConstraints = false
        matchStack.distribution = .fillEqually

        // Vertical stack for the main label and the match details
        let stack = UIStackView(arrangedSubviews: [playedWithLabel, matchStack])
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.distribution = .fillEqually

        // Layout constraints
        contentContainer.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentContainer.topAnchor),
            stack.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor)
        ])
    }
}
