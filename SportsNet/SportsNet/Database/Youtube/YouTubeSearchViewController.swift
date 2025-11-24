//
//  YouTubeSearchViewController.swift
//  SportsNet
//
//  Created by Rikki on 9/11/2025.
//

import UIKit

class YouTubeSearchViewController: UIViewController {

    private let searchBar = UISearchBar()
    private let tableView = UITableView()
    private var videos: [YouTubeVideo] = []
    private var isSearching = false

    /// Closure executed when a video is selected, returning the video URL string.
    var onVideoSelected: ((String) -> Void)?


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }


    // MARK: - Setup UI

    private func setupUI() {
        title = "Search YouTube"
        view.backgroundColor = .systemBackground

        // Navigation buttons
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .cancel,
            target: self,
            action: #selector(cancelTapped)
        )

        // Search bar setup
        searchBar.delegate = self
        searchBar.placeholder = "Search for highlights..."
        searchBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(searchBar)

        // Table view setup
        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(YouTubeVideoCell.self, forCellReuseIdentifier: YouTubeVideoCell.identifier)
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 100
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)

        // Constraints
        NSLayoutConstraint.activate([
            searchBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            searchBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            searchBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            tableView.topAnchor.constraint(equalTo: searchBar.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        // Show keyboard immediately upon presentation
        searchBar.becomeFirstResponder()
    }


    // MARK: - Actions

    @objc private func cancelTapped() {
        dismiss(animated: true)
    }


    // MARK: - Search

    /// Initiates a search for YouTube videos using the provided query.
    ///
    /// - Parameter query: The search string.
    private func performSearch(query: String) {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else {
            return
        }

        isSearching = true

        // Show loading indicator
        let activityIndicator = UIActivityIndicatorView(style: .medium)
        activityIndicator.startAnimating()
        navigationItem.rightBarButtonItem = UIBarButtonItem(customView: activityIndicator)

        YouTubeAPIManager.shared.searchVideos(query: query) { [weak self] result in
            DispatchQueue.main.async {
                self?.isSearching = false
                self?.navigationItem.rightBarButtonItem = nil

                switch result {
                case .success(let videos):
                    self?.videos = videos
                    self?.tableView.reloadData()

                    if videos.isEmpty {
                        self?.showEmptyState()
                    }

                case .failure(let error):
                    print("Search error: \(error.localizedDescription)")
                    self?.showErrorAlert(message: error.localizedDescription)
                }
            }
        }
    }


    /// Displays a label in the table view's background indicating that no results were found.
    private func showEmptyState() {
        let label = UILabel()
        label.text = "No videos found"
        label.textColor = .secondaryLabel
        label.textAlignment = .center
        tableView.backgroundView = label
    }


    /// Presents an alert controller to display an error message.
    ///
    /// - Parameter message: The error description to show the user.
    private func showErrorAlert(message: String) {
        let alert = UIAlertController(
            title: "Error",
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}


// MARK: - UISearchBarDelegate

extension YouTubeSearchViewController: UISearchBarDelegate {
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()

        guard let query = searchBar.text else { return }
        performSearch(query: query)
    }


    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        if searchText.isEmpty {
            // Clear results and background when search text is cleared
            videos = []
            tableView.reloadData()
            tableView.backgroundView = nil
        }
    }
}


// MARK: - UITableViewDataSource

extension YouTubeSearchViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return videos.count
    }


    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: YouTubeVideoCell.identifier, for: indexPath) as? YouTubeVideoCell else {
            return UITableViewCell()
        }

        let video = videos[indexPath.row]
        cell.configure(with: video)
        return cell
    }
}


// MARK: - UITableViewDelegate

extension YouTubeSearchViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)

        let video = videos[indexPath.row]
        let videoURL = YouTubeAPIManager.shared.getVideoURL(from: video.videoId)

        onVideoSelected?(videoURL)
        dismiss(animated: true)
    }
}


// MARK: - YouTubeVideoCell

class YouTubeVideoCell: UITableViewCell {
    static let identifier = "YouTubeVideoCell"

    private let thumbnailImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 8
        imageView.backgroundColor = .systemGray5
        imageView.translatesAutoresizingMaskIntoConstraints = false
        return imageView
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.numberOfLines = 2
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let channelLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 13, weight: .regular)
        label.textColor = .secondaryLabel
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupViews()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    private func setupViews() {
        contentView.addSubview(thumbnailImageView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(channelLabel)

        // Layout constraints for the cell components
        NSLayoutConstraint.activate([
            thumbnailImageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 12),
            thumbnailImageView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            thumbnailImageView.widthAnchor.constraint(equalToConstant: 120),
            thumbnailImageView.heightAnchor.constraint(equalToConstant: 68),
            thumbnailImageView.topAnchor.constraint(greaterThanOrEqualTo: contentView.topAnchor, constant: 12),
            thumbnailImageView.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -12),

            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            titleLabel.leadingAnchor.constraint(equalTo: thumbnailImageView.trailingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -12),

            channelLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            channelLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            channelLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            channelLabel.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -12)
        ])
    }


    /// Configures the cell with data from a `YouTubeVideo` object.
    ///
    /// - Parameter video: The video data to display.
    func configure(with video: YouTubeVideo) {
        titleLabel.text = video.title
        channelLabel.text = video.channelTitle

        // Load thumbnail image asynchronously
        thumbnailImageView.image = nil
        if let url = URL(string: video.thumbnailURL) {
            URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
                if let data = data, let image = UIImage(data: data) {
                    DispatchQueue.main.async {
                        self?.thumbnailImageView.image = image
                    }
                }
            }.resume()
        }
    }


    override func prepareForReuse() {
        super.prepareForReuse()
        // Reset properties to avoid showing old data during reuse
        thumbnailImageView.image = nil
        titleLabel.text = nil
        channelLabel.text = nil
    }
}
