//
//  PostCollectionViewCell.swift
//  SportsNet
//
//  Created by Rikki on 15/10/2025.
//

import UIKit
import Foundation

class PostCollectionViewCell: UICollectionViewCell {

    // MARK: - Class Attributes

    static let identifier = "PostCollectionViewCell"

    private var postCardView: PostCardView?


    // MARK: - Initialisation

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = .clear
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Configuration

    /// Configures the cell to display a specific post by instantiating and embedding the correct `PostCardView` subclass.
    ///
    /// - Parameters:
    ///   - post: The `Post` data model to display.
    ///   - delegate: The delegate to handle actions within the card view.
    func configure(with post: Post, delegate: PostCardViewDelegate) {
        // Remove any previously displayed PostCardView instance
        postCardView?.removeFromSuperview()

        // Instantiate the correct PostCardView subclass based on the post type
        let card: PostCardView
        switch post.post_type {
        case "hit":
            card = HitPostCardView(post: post)
        case "match":
            card = MatchPostCardView(post: post)
        case "listing":
            card = ListingPostCardView(post: post)
        case "schedule":
            card = SchedulePostCardView(post: post)
        default:
            card = PostCardView(post: post)
        }

        // Set the delegate for the new PostCardView
        card.delegate = delegate

        // Add the new card view and set constraints to fill the content view
        postCardView = card
        contentView.addSubview(card)
        card.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            card.topAnchor.constraint(equalTo: contentView.topAnchor),
            card.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            card.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            card.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])
    }


    override func preferredLayoutAttributesFitting(_ layoutAttributes: UICollectionViewLayoutAttributes) -> UICollectionViewLayoutAttributes {
        layoutIfNeeded()
        let targetSize = CGSize(width: layoutAttributes.frame.width, height: UIView.layoutFittingCompressedSize.height)
        // Use Auto Layout to determine the height based on the content
        let autoLayoutSize = contentView.systemLayoutSizeFitting(targetSize,
                                                                 withHorizontalFittingPriority: .required,
                                                                 verticalFittingPriority: .fittingSizeLevel)
        var newFrame = layoutAttributes.frame
        newFrame.size.height = autoLayoutSize.height
        layoutAttributes.frame = newFrame
        return layoutAttributes
    }


    // MARK: - Helpers

    /// Calculates the required height for a given post card view based on its content.
    ///
    /// This method is used by the collection view layout to determine the dynamic height of the cell.
    /// - Parameters:
    ///   - post: The `Post` data model.
    ///   - width: The fixed width for which to calculate the height.
    /// - Returns: The calculated height as a `CGFloat`.
    func calculateHeight(for post: Post, width: CGFloat) -> CGFloat {
        let view: PostCardView

        // Instantiate the correct PostCardView subclass
        switch post.post_type {
        case "hit":
            view = HitPostCardView(post: post)
        case "listing":
            view = ListingPostCardView(post: post)
        case "schedule":
            view = SchedulePostCardView(post: post)
        case "match":
            view = MatchPostCardView(post: post)
        default:
            view = PostCardView(post: post)
        }

        // Set up temporary constraints for height calculation
        view.translatesAutoresizingMaskIntoConstraints = false
        view.widthAnchor.constraint(equalToConstant: width).isActive = true

        // Force layout pass
        view.setNeedsLayout()
        view.layoutIfNeeded()

        // Ask Auto Layout for the fitting size
        let targetSize = CGSize(width: width, height: UIView.layoutFittingCompressedSize.height)
        let size = view.systemLayoutSizeFitting(
            targetSize,
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )

        return size.height
    }
}
