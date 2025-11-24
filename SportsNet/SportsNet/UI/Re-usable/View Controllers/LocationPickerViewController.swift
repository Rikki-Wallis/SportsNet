//
//  LocationPickerViewController.swift
//  SportsNet
//
//  Created by Rikki on 14/10/2025.
//

import UIKit
import MapKit

class LocationPickerViewController: UIViewController, UIGestureRecognizerDelegate {

    // MARK: - Class Attributes

    /// Closure executed when a location is successfully selected and confirmed.
    var onLocationSelected: ((Location) -> Void)?

    private let mapView = MKMapView()
    private var selectedPlacemark: MKPlacemark?

    private lazy var searchController: UISearchController = {
        let search = UISearchController(searchResultsController: nil)
        search.searchResultsUpdater = self
        search.obscuresBackgroundDuringPresentation = false
        search.searchBar.placeholder = "Search for a place"
        search.searchBar.delegate = self
        return search
    }()

    private let doneButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Done", for: .normal)
        button.backgroundColor = .systemBlue
        button.setTitleColor(.white, for: .normal)
        button.layer.cornerRadius = 8
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Pick a Location"
        view.backgroundColor = .systemBackground
        setupMap()
        setupSearch()
        setupDoneButton()
    }


    // MARK: - Setup UI

    /// Configures the map view and adds it to the view hierarchy, along with a tap gesture recognizer.
    private func setupMap() {
        view.addSubview(mapView)
        mapView.translatesAutoresizingMaskIntoConstraints = false
        // Set map view constraints
        NSLayoutConstraint.activate([
            mapView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            mapView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            mapView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            mapView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(mapTapped(_:)))
        tapGesture.delegate = self
        mapView.addGestureRecognizer(tapGesture)
    }


    /// Configures and assigns the search controller to the navigation item.
    private func setupSearch() {
        navigationItem.searchController = searchController
        definesPresentationContext = true
    }


    /// Configures and adds the done button to the view, setting up its constraints and action.
    private func setupDoneButton() {
        view.addSubview(doneButton)
        // Set done button constraints
        NSLayoutConstraint.activate([
            doneButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),
            doneButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            doneButton.widthAnchor.constraint(equalToConstant: 120),
            doneButton.heightAnchor.constraint(equalToConstant: 44)
        ])
        doneButton.addTarget(self, action: #selector(doneButtonTapped), for: .touchUpInside)
    }


    // MARK: - Location Management

    /// Places a pin annotation on the map at the specified coordinate and centers the map on it.
    ///
    /// - Parameters:
    ///   - coordinate: The geographic coordinate for the pin.
    ///   - title: The title to display on the annotation.
    private func dropPin(at coordinate: CLLocationCoordinate2D, with title: String) {
        // Clear existing annotations
        mapView.removeAnnotations(mapView.annotations)

        let annotation = MKPointAnnotation()
        annotation.coordinate = coordinate
        annotation.title = title
        mapView.addAnnotation(annotation)

        // Zoom the map to the new location
        mapView.setRegion(MKCoordinateRegion(center: coordinate, latitudinalMeters: 1000, longitudinalMeters: 1000), animated: true)
    }


    // MARK: - Actions

    /// Handles a tap gesture on the map, reversing geocoding the coordinate to get a placemark.
    ///
    /// - Parameter gesture: The tap gesture recognizer.
    @objc private func mapTapped(_ gesture: UITapGestureRecognizer) {
        let point = gesture.location(in: mapView)
        let coordinate = mapView.convert(point, toCoordinateFrom: mapView)

        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)

        let geocoder = CLGeocoder()
        // Convert coordinate to placemark (reverse geocode)
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, error in
            guard let self = self else { return }

            if let placemark = placemarks?.first {
                self.selectedPlacemark = MKPlacemark(placemark: placemark)
                self.dropPin(at: coordinate, with: placemark.name ?? "Selected Location")
            } else {
                self.selectedPlacemark = nil
                self.dropPin(at: coordinate, with: "Unnamed Location")
            }
        }
    }


    /// Confirms the selected location, calls the selection handler, and dismisses the view controller.
    @objc private func doneButtonTapped() {
        // Ensure a location has been selected before proceeding
        guard let placemark = selectedPlacemark else {
            let alert = UIAlertController(title: "No Location Selected", message: "Please tap on the map or search for a place.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }

        let name = placemark.name ?? "Unnamed Location"
        let coordinate = placemark.coordinate

        // Create the final Location object and notify the handler
        let selectedLocation = Location(name: name, latitude: coordinate.latitude, longitude: coordinate.longitude)
        onLocationSelected?(selectedLocation)
        dismiss(animated: true)
    }
}


// MARK: - Extensions

extension LocationPickerViewController: UISearchResultsUpdating, UISearchBarDelegate {

    /// Required method for `UISearchResultsUpdating`, unused in this setup.
    func updateSearchResults(for searchController: UISearchController) {
        // no-op
    }


    /// Handles the search bar's "Search" button click, performing a local map search.
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()

        guard let searchText = searchBar.text, !searchText.isEmpty else { return }

        let searchRequest = MKLocalSearch.Request()
        searchRequest.naturalLanguageQuery = searchText

        let search = MKLocalSearch(request: searchRequest)
        search.start { [weak self] response, error in
            guard let self = self else { return }

            // Use the first map item result to update the map pin
            if let firstMapItem = response?.mapItems.first {
                self.selectedPlacemark = firstMapItem.placemark
                self.dropPin(at: firstMapItem.placemark.coordinate, with: firstMapItem.name ?? "Result")
            }
        }
    }
}
