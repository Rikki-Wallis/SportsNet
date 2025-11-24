//
//  GameDetailsViewController.swift
//  SportsNet
//
//  Created by Rikki on 9/11/2025.
//

import UIKit
import MapKit

public class GameDetailsViewController: UIViewController {

    // MARK: - Class Attributes

    let game: Game

    // UI Elements
    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    private let dateHeadingLabel = UILabel()
    private let dateLabel = UILabel()

    private let locationHeadingLabel = UILabel()
    private let locationLabel = UILabel()
    private let mapView = MKMapView()

    private let infoHeadingLabel = UILabel()
    private let infoLabel = UILabel()


    // MARK: - Initialization

    /// Initializes the view controller with the game data to display.
    ///
    /// - Parameter game: The `Game` object whose details will be shown.
    init(game: Game) {
        self.game = game
        super.init(nibName: nil, bundle: nil)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Lifecycle

    public override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        configureUI()
        configureLayout()
        populateData()
    }


    // MARK: - View Setup

    /// Configures the visual appearance and hierarchy of all UI elements.
    private func configureUI() {
        // Setup scroll view and stack view for dynamic content arrangement
        view.addSubview(scrollView)
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        contentStack.axis = .vertical
        contentStack.spacing = 20
        contentStack.translatesAutoresizingMaskIntoConstraints = false

        // Configure heading labels' font and color
        [dateHeadingLabel, locationHeadingLabel, infoHeadingLabel].forEach {
            $0.font = .boldSystemFont(ofSize: 18)
            $0.textColor = .label
        }

        dateHeadingLabel.text = "Game Time"
        locationHeadingLabel.text = "Location"
        infoHeadingLabel.text = "Info"

        // Configure value labels' appearance
        [dateLabel, locationLabel, infoLabel].forEach {
            $0.textColor = .secondaryLabel
            $0.numberOfLines = 0
            $0.font = .systemFont(ofSize: 16)
        }

        // Configure map view appearance and behavior
        mapView.layer.cornerRadius = 12
        mapView.clipsToBounds = true
        mapView.heightAnchor.constraint(equalToConstant: 200).isActive = true
        mapView.isScrollEnabled = false
        mapView.isZoomEnabled = false
        mapView.isUserInteractionEnabled = true

        // Add tap gesture to allow opening the location in the external Maps app
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(openInMaps))
        mapView.addGestureRecognizer(tapGesture)

        // Add all components to the vertical stack view in order
        contentStack.addArrangedSubview(dateHeadingLabel)
        contentStack.addArrangedSubview(dateLabel)
        contentStack.addArrangedSubview(locationHeadingLabel)
        contentStack.addArrangedSubview(locationLabel)
        contentStack.addArrangedSubview(mapView)
        contentStack.addArrangedSubview(infoHeadingLabel)
        contentStack.addArrangedSubview(infoLabel)
    }


    /// Establishes the Auto Layout constraints for the scroll view and its content stack.
    private func configureLayout() {
        NSLayoutConstraint.activate([
            // Scroll view pinned to the safe area edges
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            // Content stack pinned to scroll view content area with padding
            contentStack.topAnchor.constraint(equalTo: scrollView.topAnchor, constant: 20),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor, constant: -20),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.leadingAnchor, constant: 16),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.trailingAnchor, constant: -16),
            
            // Stack view width constrained to match scroll view width minus horizontal padding
            contentStack.widthAnchor.constraint(equalTo: scrollView.widthAnchor, constant: -32)
        ])
    }


    // MARK: - Data Management

    /// Fills the UI elements with the data from the `game` property.
    private func populateData() {
        // Format and display the game date/time
        if let date = game.date {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            dateLabel.text = formatter.string(from: date)
        } else {
            dateLabel.text = "No date provided"
        }

        // Display location name and configure the map view
        if let location = game.location {
            locationLabel.text = location.name

            // Set up map coordinate and annotation
            let coordinate = CLLocationCoordinate2D(latitude: location.latitude, longitude: location.longitude)
            let annotation = MKPointAnnotation()
            annotation.coordinate = coordinate
            annotation.title = location.name
            mapView.addAnnotation(annotation)

            // Center the map view on the location with a reasonable span
            let region = MKCoordinateRegion(center: coordinate, latitudinalMeters: 800, longitudinalMeters: 800)
            mapView.setRegion(region, animated: false)
        } else {
            locationLabel.text = "No location available"
            mapView.isHidden = true
        }

        // Display additional game information
        if let info = game.info, !info.isEmpty {
            infoLabel.text = info
        } else {
            infoLabel.text = "No additional game information."
        }
    }


    // MARK: - Actions

    /// Attempts to open the game's location in the native Apple Maps application.
    @objc private func openInMaps() {
        guard let location = game.location else { return }

        // Create the map item with coordinate and name
        let coordinate = CLLocationCoordinate2D(latitude: location.latitude, longitude: location.longitude)
        let placemark = MKPlacemark(coordinate: coordinate)
        let mapItem = MKMapItem(placemark: placemark)
        mapItem.name = location.name
        
        // Define launch options to center the map and set a zoom level
        mapItem.openInMaps(launchOptions: [
            MKLaunchOptionsMapCenterKey: NSValue(mkCoordinate: coordinate),
            MKLaunchOptionsMapSpanKey: NSValue(mkCoordinateSpan: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05))
        ])
    }
}
