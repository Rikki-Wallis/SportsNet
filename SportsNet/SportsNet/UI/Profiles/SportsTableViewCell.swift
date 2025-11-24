import UIKit
import YouTubeiOSPlayerHelper

// Helper extension to blend two UIColors
extension UIColor {
    /// Blends the receiver color with another color by a specified fraction.
    ///
    /// - Parameters:
    ///   - fraction: The proportion of the target color to use in the blend (0.0 to 1.0).
    ///   - color: The target color to blend with.
    /// - Returns: A new `UIColor` that is a blend of the two colors.
    func blended(withFraction fraction: CGFloat, of color: UIColor) -> UIColor {
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        self.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        color.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        return UIColor(
            red: r1 * (1 - fraction) + r2 * fraction,
            green: g1 * (1 - fraction) + g2 * fraction,
            blue: b1 * (1 - fraction) + b2 * fraction,
            alpha: a1 * (1 - fraction) + a2 * fraction
        )
    }
}

class SportsTableViewCell: UITableViewCell {

    // MARK: - Class Attributes
    static let identifier = "SportsTableViewCell"
    private var currentVideoID: String?
    private var isPlayerLoaded = false


    // MARK: - UI Components
    private let sportLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 16, weight: .medium)
        label.textColor = .label
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let thumbnailContainerView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = .systemGray6
        view.layer.cornerRadius = 8
        view.clipsToBounds = true
        return view
    }()

    private let thumbnailImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.backgroundColor = .systemGray5
        return imageView
    }()

    private let playButton: UIButton = {
        let button = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 40, weight: .medium)
        let playImage = UIImage(systemName: "play.circle.fill", withConfiguration: config)
        button.setImage(playImage, for: .normal)
        button.tintColor = .white
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = UIColor.black.withAlphaComponent(0.5)
        button.layer.cornerRadius = 35
        return button
    }()

    private let youtubePlayerView: YTPlayerView = {
        let player = YTPlayerView()
        player.translatesAutoresizingMaskIntoConstraints = false
        player.layer.cornerRadius = 8
        player.clipsToBounds = true
        player.isHidden = true
        return player
    }()

    private let addVideoButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("+ Add Highlight", for: .normal)
        button.setTitleColor(.systemBlue, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 14, weight: .medium)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.1)
        button.layer.cornerRadius = 8
        return button
    }()
    
    private let changeVideoButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Change Video", for: .normal)
        button.setTitleColor(.systemBlue, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 12, weight: .medium)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.1)
        button.layer.cornerRadius = 6
        button.contentEdgeInsets = UIEdgeInsets(top: 6, left: 12, bottom: 6, right: 12)
        return button
    }()


    // MARK: - Properties
    
    private var gradientLayer: CAGradientLayer?
    /// Height constraint for the video container, activated when a video exists.
    private var videoContainerHeightConstraint: NSLayoutConstraint!
    /// Height constraint for the add button, activated when no video exists.
    private var addVideoButtonHeightConstraint: NSLayoutConstraint!
    
    /// Callback closure that executes when either the "Add Highlight" or "Change Video" button is tapped.
    var onAddVideoTapped: (() -> Void)?


    // MARK: - Initializers
    
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupViews()
        setupConstraints()
        contentView.clipsToBounds = true
        backgroundColor = .clear

        addVideoButton.addTarget(self, action: #selector(addVideoButtonTapped), for: .touchUpInside)
        changeVideoButton.addTarget(self, action: #selector(changeVideoButtonTapped), for: .touchUpInside)
        playButton.addTarget(self, action: #selector(playButtonTapped), for: .touchUpInside)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Setup UI
    
    /// Adds all subviews to the view hierarchy.
    private func setupViews() {
        contentView.addSubview(sportLabel)
        contentView.addSubview(thumbnailContainerView)
        contentView.addSubview(addVideoButton)
        
        thumbnailContainerView.addSubview(thumbnailImageView)
        thumbnailContainerView.addSubview(youtubePlayerView)
        thumbnailContainerView.addSubview(playButton)
        thumbnailContainerView.addSubview(changeVideoButton)
    }


    /// Configures and activates the Auto Layout constraints for all subviews.
    private func setupConstraints() {
        // Sport label constraints
        NSLayoutConstraint.activate([
            sportLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            sportLabel.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 15),
            sportLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -15)
        ])

        // Thumbnail container constraints
        videoContainerHeightConstraint = thumbnailContainerView.heightAnchor.constraint(equalToConstant: 180)
        videoContainerHeightConstraint.priority = UILayoutPriority(999)

        NSLayoutConstraint.activate([
            thumbnailContainerView.topAnchor.constraint(equalTo: sportLabel.bottomAnchor, constant: 8),
            thumbnailContainerView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 15),
            thumbnailContainerView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -15),
            thumbnailContainerView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12),
            videoContainerHeightConstraint
        ])

        // Thumbnail image view (fills container)
        NSLayoutConstraint.activate([
            thumbnailImageView.topAnchor.constraint(equalTo: thumbnailContainerView.topAnchor),
            thumbnailImageView.leadingAnchor.constraint(equalTo: thumbnailContainerView.leadingAnchor),
            thumbnailImageView.trailingAnchor.constraint(equalTo: thumbnailContainerView.trailingAnchor),
            thumbnailImageView.bottomAnchor.constraint(equalTo: thumbnailContainerView.bottomAnchor)
        ])

        // YouTube player view (fills container)
        NSLayoutConstraint.activate([
            youtubePlayerView.topAnchor.constraint(equalTo: thumbnailContainerView.topAnchor),
            youtubePlayerView.leadingAnchor.constraint(equalTo: thumbnailContainerView.leadingAnchor),
            youtubePlayerView.trailingAnchor.constraint(equalTo: thumbnailContainerView.trailingAnchor),
            youtubePlayerView.bottomAnchor.constraint(equalTo: thumbnailContainerView.bottomAnchor)
        ])

        // Play button (centered)
        NSLayoutConstraint.activate([
            playButton.centerXAnchor.constraint(equalTo: thumbnailContainerView.centerXAnchor),
            playButton.centerYAnchor.constraint(equalTo: thumbnailContainerView.centerYAnchor),
            playButton.widthAnchor.constraint(equalToConstant: 70),
            playButton.heightAnchor.constraint(equalToConstant: 70)
        ])
        
        // Change video button (bottom right corner)
        NSLayoutConstraint.activate([
            changeVideoButton.trailingAnchor.constraint(equalTo: thumbnailContainerView.trailingAnchor, constant: -12),
            changeVideoButton.bottomAnchor.constraint(equalTo: thumbnailContainerView.bottomAnchor, constant: -12)
        ])

        // Add video button constraints
        addVideoButtonHeightConstraint = addVideoButton.heightAnchor.constraint(equalToConstant: 40)
        addVideoButtonHeightConstraint.priority = UILayoutPriority(999)

        NSLayoutConstraint.activate([
            addVideoButton.topAnchor.constraint(equalTo: sportLabel.bottomAnchor, constant: 8),
            addVideoButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 15),
            addVideoButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -15),
            addVideoButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12),
            addVideoButtonHeightConstraint
        ])
    }


    /// Configures and applies a gradient background layer to the cell.
    private func setupGradient() {
        let color = UIColor.systemBackground
        gradientLayer?.removeFromSuperlayer()

        let gradient = CAGradientLayer()
        gradient.frame = contentView.bounds

        let leftColor = color.blended(withFraction: 0.95, of: .systemBackground)
        let middleColor = color.blended(withFraction: 0.7, of: .systemBackground)
        let rightColor = color

        gradient.colors = [leftColor.cgColor, middleColor.cgColor, rightColor.cgColor]
        gradient.locations = [0.0, 0.5, 1.0]
        gradient.startPoint = CGPoint(x: 0, y: 0.5)
        gradient.endPoint = CGPoint(x: 1, y: 0.5)

        contentView.layer.insertSublayer(gradient, at: 0)
        gradientLayer = gradient
    }


    // MARK: - Lifecycle
    
    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer?.frame = contentView.bounds
    }


    override func prepareForReuse() {
        super.prepareForReuse()
        youtubePlayerView.stopVideo()
        thumbnailImageView.image = nil
        youtubePlayerView.isHidden = true
        thumbnailImageView.isHidden = false
        playButton.isHidden = false
        changeVideoButton.isHidden = true
        isPlayerLoaded = false
        currentVideoID = nil
        onAddVideoTapped = nil
    }


    // MARK: - Configuration
    
    /// Configures the cell with a sport, highlight URL, and editing permissions.
    ///
    /// - Parameters:
    ///   - sport: The `Sport` model to display.
    ///   - highlightURL: An optional YouTube URL string.
    ///   - canEdit: A boolean indicating if the user has permission to edit the video.
    func configure(with sport: Sport, highlightURL: String?, canEdit: Bool = false) {
        sportLabel.text = sport.displayName
        sportLabel.textColor = .label

        if let youtubeURL = highlightURL, !youtubeURL.isEmpty {
            if let videoID = extractYouTubeVideoID(from: youtubeURL) {
                showYouTubeThumbnail(videoID: videoID, canEdit: canEdit)
            } else {
                showAddButton(canEdit: canEdit)
            }
        } else {
            showAddButton(canEdit: canEdit)
        }

        setupGradient()
    }


    // MARK: - Player and Button Management
    
    /// Configures the cell to display a YouTube video thumbnail and play button.
    ///
    /// - Parameters:
    ///   - videoID: The YouTube video ID.
    ///   - canEdit: If `true`, the "Change Video" button will be shown.
    private func showYouTubeThumbnail(videoID: String, canEdit: Bool = false) {
        currentVideoID = videoID
        isPlayerLoaded = false
        
        thumbnailContainerView.isHidden = false
        addVideoButton.isHidden = true
        
        videoContainerHeightConstraint.isActive = true
        addVideoButtonHeightConstraint.isActive = false
        
        thumbnailImageView.isHidden = false
        playButton.isHidden = false
        youtubePlayerView.isHidden = true
        
        // Show the change button only if editing is allowed
        changeVideoButton.isHidden = !canEdit
        
        // Load cached thumbnail using StorageManager
        let thumbnailURL = "https://img.youtube.com/vi/\(videoID)/maxresdefault.jpg"
        
        StorageManager.shared.downloadImage(for: thumbnailURL) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let image):
                    self?.thumbnailImageView.image = image
                case .failure:
                    // Fallback to standard quality thumbnail on failure
                    let fallbackURL = "https://img.youtube.com/vi/\(videoID)/hqdefault.jpg"
                    StorageManager.shared.downloadImage(for: fallbackURL) { fallbackResult in
                        DispatchQueue.main.async {
                            if case .success(let image) = fallbackResult {
                                self?.thumbnailImageView.image = image
                            }
                        }
                    }
                }
            }
        }
    }

    
    /// Hides the thumbnail and loads the YouTube player to autoplay the video.
    private func loadAndPlayVideo() {
        guard let videoID = currentVideoID, !isPlayerLoaded else { return }
        
        isPlayerLoaded = true
        thumbnailImageView.isHidden = true
        playButton.isHidden = true
        changeVideoButton.isHidden = true
        youtubePlayerView.isHidden = false

        let playerVars: [String: Any] = [
            "playsinline": 1,
            "controls": 1,
            "showinfo": 0,
            "rel": 0,
            "modestbranding": 1,
            "autoplay": 1
        ]
        youtubePlayerView.load(withVideoId: videoID, playerVars: playerVars)
    }

    
    /// Configures the cell to show the "Add Highlight" button (if permitted) or nothing.
    ///
    /// - Parameter canEdit: If `true`, the "Add Highlight" button is shown.
    private func showAddButton(canEdit: Bool) {
        thumbnailContainerView.isHidden = true
        addVideoButton.isHidden = !canEdit
        changeVideoButton.isHidden = true
        
        // Deactivate video height and activate button height (if editable)
        videoContainerHeightConstraint.isActive = false
        addVideoButtonHeightConstraint.isActive = canEdit
    }


    // MARK: - Helper Methods
    
    /// Extracts the video ID from various YouTube URL formats.
    ///
    /// - Parameter url: The YouTube URL string.
    /// - Returns: The extracted video ID as a string, or `nil` if not found.
    private func extractYouTubeVideoID(from url: String) -> String? {
        var videoID: String?

        if url.contains("youtube.com/watch") {
            if let urlComponents = URLComponents(string: url),
               let queryItems = urlComponents.queryItems,
               let vParam = queryItems.first(where: { $0.name == "v" }) {
                videoID = vParam.value
            }
        } else if url.contains("youtu.be/") {
            videoID = url.components(separatedBy: "youtu.be/").last?.components(separatedBy: "?").first
        } else if url.contains("youtube.com/embed/") {
            videoID = url.components(separatedBy: "youtube.com/embed/").last?.components(separatedBy: "?").first
        }

        return videoID
    }


    // MARK: - Actions
    
    /// Triggers the `onAddVideoTapped` closure when the "Add Highlight" button is pressed.
    @objc private func addVideoButtonTapped() {
        onAddVideoTapped?()
    }
    
    
    /// Triggers the `onAddVideoTapped` closure when the "Change Video" button is pressed.
    @objc private func changeVideoButtonTapped() {
        onAddVideoTapped?()
    }

    
    /// Triggers the video playback when the play button is pressed.
    @objc private func playButtonTapped() {
        loadAndPlayVideo()
    }
}
