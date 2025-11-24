//
//  HitPostCardView.swift
//  SportsNet
//
//  Created by Rikki on 15/10/2025.
//

import UIKit
import Foundation

class HitPostCardView: PostCardView {

    // MARK: - Class Attributes

    let playedWithLabel = UILabel()
    let teamView = TeamRowView()


    // MARK: - Configuration

    /// Configures the card view specifically for a "hit" post, displaying the sport played and the list of participating users.
    ///
    /// This overrides the base configuration to customize the content area with a label and a team row.
    /// - Parameter post: The `Post` data object to configure the view with.
    override func configureWithPost(_ post: Post) {
        super.configureWithPost(post)

        var sportName: String?
        let group = DispatchGroup()
        group.enter()

        // Fetch the name of the sport associated with the post ID
        FirestoreManager.shared.fetchField(for: Fetch.sports, with: post.sport_id, fieldName: Fetch.name, as: String.self) { result, error in
            if let error = error {
                print("Error occured fetching sport in HitPostCard: \(error)")
                return
            } else if let result = result {
                sportName = result
            } else {
                print("Could not find result for sport in HitPostCard")
                return
            }
            group.leave()
        }

        // Once the sport name is fetched, update the label
        group.notify(queue: .main) {
            self.playedWithLabel.font = UIFont.boldSystemFont(ofSize: 20)
            self.playedWithLabel.textColor = .systemBackground
            self.playedWithLabel.textAlignment = .center
            self.playedWithLabel.text = "Played \(sportName ?? "") With"
        }

        // Configure teamView appearance and constraints
        teamView.translatesAutoresizingMaskIntoConstraints = false
        teamView.delegate = nil
        teamView.handleColor = .systemBackground
        teamView.showAddButton = false
        teamView.heightAnchor.constraint(equalToConstant: 80).isActive = true

        // Clear previous content before adding new elements
        contentContainer.subviews.forEach { $0.removeFromSuperview() }

        // Create a stack view to arrange the label and the team view vertically
        let stack = UIStackView(arrangedSubviews: [playedWithLabel, teamView])
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false

        // Add the stack view to the container and apply constraints
        contentContainer.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentContainer.topAnchor),
            stack.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor)
        ])

        // Load user data for the players listed in the post
        if let playersIDS = post.players {
            FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: playersIDS, as: User.self) { result in
                switch result {
                case .success(let players):
                    self.teamView.updatePlayers(players)
                case .failure(_):
                    let _ : String?

                }
            }
        }
    }
}
