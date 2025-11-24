import UIKit
import FirebaseFirestore
import CoreLocation

class SearchViewController: UIViewController, UISearchBarDelegate, CLLocationManagerDelegate {

    // MARK: - UI Components

    let filterControl = UISegmentedControl(items: SearchCategory.allCases.map {$0.rawValue})
    let searchController = UISearchController(searchResultsController: nil)
    let containerView = UIView()

    // MARK: - Distance Filter UI

    let distanceSlider = UISlider()
    let distanceLabel = UILabel()
    let sliderContainer = UIView()

    // MARK: - Child View Controllers

    private lazy var usersVC = UsersTableViewController()
    private lazy var clubsVC = ClubsTableViewController()
    private lazy var listingsVC = HomeViewController()
    private var currentVC: UIViewController?

    // MARK: - Location Management

    let locationManager = CLLocationManager()
    var currentLocation: CLLocation?


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        view.backgroundColor = .systemBackground

        // Configure View
        configureSearchBar()
        configureFilter()
        configureSlider()
        configureLayout()

        // Initialize and set up CLLocationManager
        setupLocationManager()

        // Set view controller to initial users controller
        switchToController(usersVC)
    }


    // MARK: - Setup

    /// Initializes and configures the location manager for receiving user location updates.
    private func setupLocationManager() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters

        // Check current authorization status
        let status = locationManager.authorizationStatus

        switch status {
        case .notDetermined:
            print("Requesting location authorization...")
            locationManager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            print("Location authorized, starting updates...")
            locationManager.startUpdatingLocation()
        case .denied, .restricted:
            print("Location access denied or restricted")
        @unknown default:
            break
        }
    }


    /// Configures the search bar and sets it in the navigation item.
    func configureSearchBar() {
        searchController.searchBar.placeholder = "Search for athletes, clubs, teams..."
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.searchBar.delegate = self
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false
    }


    /// Configures the segmented control used for switching search categories.
    func configureFilter() {
        filterControl.selectedSegmentIndex = 0
        filterControl.addTarget(self, action: #selector(filterChanged), for: .valueChanged)
    }


    /// Configures the distance slider and label, setting initial values.
    func configureSlider() {
        sliderContainer.backgroundColor = .systemBackground
        sliderContainer.translatesAutoresizingMaskIntoConstraints = false
        // Hidden by default for non-listing searches
        sliderContainer.isHidden = true

        distanceLabel.text = "Distance: 10 km"
        distanceLabel.font = .systemFont(ofSize: 14)
        distanceLabel.textColor = .secondaryLabel
        distanceLabel.translatesAutoresizingMaskIntoConstraints = false

        distanceSlider.minimumValue = 1
        distanceSlider.maximumValue = 100
        distanceSlider.value = 10
        distanceSlider.isContinuous = true
        distanceSlider.translatesAutoresizingMaskIntoConstraints = false
        distanceSlider.addTarget(self, action: #selector(sliderValueChanged), for: .valueChanged)

        sliderContainer.addSubview(distanceLabel)
        sliderContainer.addSubview(distanceSlider)

        // Constraints for the slider container contents
        NSLayoutConstraint.activate([
            distanceLabel.topAnchor.constraint(equalTo: sliderContainer.topAnchor, constant: 8),
            distanceLabel.leadingAnchor.constraint(equalTo: sliderContainer.leadingAnchor, constant: 20),
            distanceLabel.trailingAnchor.constraint(equalTo: sliderContainer.trailingAnchor, constant: -20),

            distanceSlider.topAnchor.constraint(equalTo: distanceLabel.bottomAnchor, constant: 4),
            distanceSlider.leadingAnchor.constraint(equalTo: sliderContainer.leadingAnchor, constant: 20),
            distanceSlider.trailingAnchor.constraint(equalTo: sliderContainer.trailingAnchor, constant: -20),
            distanceSlider.bottomAnchor.constraint(equalTo: sliderContainer.bottomAnchor, constant: -8),
            distanceSlider.heightAnchor.constraint(equalToConstant: 30)
        ])
    }


    /// Sets up the overall layout, positioning the filter control, slider container, and view container.
    func configureLayout() {
        filterControl.translatesAutoresizingMaskIntoConstraints = false
        containerView.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(filterControl)
        view.addSubview(sliderContainer)
        view.addSubview(containerView)

        // Constraints for primary components
        NSLayoutConstraint.activate([
            filterControl.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 4),
            filterControl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            filterControl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            sliderContainer.topAnchor.constraint(equalTo: filterControl.bottomAnchor, constant: 8),
            sliderContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            sliderContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            sliderContainer.heightAnchor.constraint(equalToConstant: 70),

            containerView.topAnchor.constraint(equalTo: sliderContainer.bottomAnchor),
            containerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            containerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            containerView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }


    // MARK: - Actions

    /// Called when the distance slider value changes.
    ///
    /// - Parameter sender: The `UISlider` that triggered the event.
    @objc func sliderValueChanged(sender: UISlider) {
        let distanceInKm = Int(sender.value)
        distanceLabel.text = "Distance: \(distanceInKm) km"

        // Filter listings by the new distance
        filterListingsByDistance(sender.value)
    }


    /// Handles the segmented control changing value, switching the displayed child view controller.
    @objc func filterChanged() {
        let selectedIndex = filterControl.selectedSegmentIndex
        let category = SearchCategory.allCases[selectedIndex]

        switch category {
        case .athletes:
            sliderContainer.isHidden = true
            switchToController(usersVC)
        case .clubs:
            sliderContainer.isHidden = true
            switchToController(clubsVC)
        case .listings:
            sliderContainer.isHidden = false
            switchToController(listingsVC)
            // Load listings with current distance filter
            filterListingsByDistance(distanceSlider.value)
        }
    }


    // MARK: - Helper Methods

    /// Filters and reloads the listings view controller with posts within the specified distance of the user's location.
    ///
    /// - Parameter maxDistanceInKm: The maximum distance in kilometers to include listings.
    func filterListingsByDistance(_ maxDistanceInKm: Float) {
        guard let userLocation = currentLocation else {
            print("User location not available yet, loading all listings...")
            // Show alert to user about location
            DispatchQueue.main.async { [weak self] in
                self?.showLocationUnavailableAlert()
            }
            loadAllListings()
            return
        }

        print("Filtering listings within \(maxDistanceInKm) km of user location")

        // Fetch all listings first
        FirestoreManager.shared.fetchDocumentsWhere(from: Fetch.posts, field: "post_type", isEqualTo: "listing", as: Post.self) { [weak self] result in
            switch result {
            case .success(let listings):
                // Filter the listings based on distance from the user
                let filteredListings = listings.filter { listing in
                    guard let listingLocation = listing.location else { return false }

                    let listingCLLocation = CLLocation(latitude: listingLocation.latitude, longitude: listingLocation.longitude)
                    let distanceInMeters = userLocation.distance(from: listingCLLocation)
                    let distanceInKilometers = distanceInMeters / 1000

                    return distanceInKilometers <= Double(maxDistanceInKm)
                }

                print("Found \(filteredListings.count) listings within \(maxDistanceInKm) km")
                DispatchQueue.main.async {
                    self?.listingsVC.reloadData(with: filteredListings)
                }
            case .failure(let error):
                print("Error fetching listings: \(error)")
            }
        }
    }


    /// Displays an alert informing the user that location services are needed for distance filtering.
    private func showLocationUnavailableAlert() {
        let alert = UIAlertController(
            title: "Location Unavailable",
            message: "Enable location services to filter listings by distance. Showing all listings for now.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "Settings", style: .default) { _ in
            if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(settingsUrl)
            }
        })
        alert.addAction(UIAlertAction(title: "OK", style: .cancel))

        // Only show once per session
        if !UserDefaults.standard.bool(forKey: "hasShownLocationAlert") {
            present(alert, animated: true)
            UserDefaults.standard.set(true, forKey: "hasShownLocationAlert")
        }
    }


    /// Fetches and displays all listings without applying any distance filter.
    func loadAllListings() {
        FirestoreManager.shared.fetchDocumentsWhere(from: Fetch.posts, field: "post_type", isEqualTo: "listing", as: Post.self) { [weak self] result in
            switch result {
            case .success(let listings):
                print("Loaded \(listings.count) total listings")
                DispatchQueue.main.async {
                    self?.listingsVC.reloadData(with: listings)
                }
            case .failure(let error):
                print("Error fetching listings: \(error)")
            }
        }
    }


    /// Transitions the displayed child view controller within the container view.
    ///
    /// - Parameter newController: The new view controller to display.
    private func switchToController(_ newController: UIViewController) {
        // Remove current vc if any
        if let current = currentVC {
            current.willMove(toParent: nil)
            current.view.removeFromSuperview()
            current.removeFromParent()
        }

        // Add new vc
        addChild(newController)
        containerView.addSubview(newController.view)
        newController.view.frame = containerView.bounds
        newController.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        newController.didMove(toParent: self)

        currentVC = newController
    }


    // MARK: - UISearchBarDelegate

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        guard !searchText.isEmpty else {
            // If search is cleared, reload based on current filter state
            let selected = SearchCategory.allCases[filterControl.selectedSegmentIndex]
            if selected == .listings {
                filterListingsByDistance(distanceSlider.value)
            }
            return
        }

        let selected = SearchCategory.allCases[filterControl.selectedSegmentIndex]
        switch selected {
        case .athletes:
            // Search users by handle
            FirestoreManager.shared.fetchDocumentsWhereFieldContains(from: Fetch.users, field: Fetch.handle, queryString: searchText, as: User.self) { [weak self] result in
                switch result {
                case .success(let users):
                    self?.usersVC.loadUsers(users: users)
                case .failure(let error):
                    print("Encountered an error: \(error)")
                }
            }
        case .clubs:
            // Search clubs by handle
            FirestoreManager.shared.fetchDocumentsWhereFieldContains(from: Fetch.clubs, field: Fetch.handle, queryString: searchText, as: Club.self) { [weak self] result in
                switch result {
                case .success(let clubs):
                    self?.clubsVC.loadClubs(clubs: clubs)
                case .failure(let error):
                    print("Encountered an error: \(error)")
                }
            }
        case .listings:
            // Search within listings by title and apply distance filter
            FirestoreManager.shared.fetchDocumentsWhere(from: Fetch.posts, field: "post_type", isEqualTo: "listing", as: Post.self) { [weak self] result in
                guard let self = self else { return }

                switch result {
                case .success(let allListings):
                    // Filter by search text in title
                    let searchFiltered = allListings.filter { post in
                        guard let title = post.title else { return false }
                        return title.localizedCaseInsensitiveContains(searchText)
                    }

                    // Apply distance filter if location is available
                    if let userLocation = self.currentLocation {
                        let distanceFiltered = searchFiltered.filter { listing in
                            guard let listingLocation = listing.location else { return false }

                            let listingCLLocation = CLLocation(latitude: listingLocation.latitude, longitude: listingLocation.longitude)
                            let distanceInMeters = userLocation.distance(from: listingCLLocation)
                            let distanceInKilometers = distanceInMeters / 1000

                            return distanceInKilometers <= Double(self.distanceSlider.value)
                        }

                        DispatchQueue.main.async {
                            self.listingsVC.reloadData(with: distanceFiltered)
                        }
                    } else {
                        // No location, just use search filter
                        DispatchQueue.main.async {
                            self.listingsVC.reloadData(with: searchFiltered)
                        }
                    }

                case .failure(let error):
                    print("Encountered an error: \(error)")
                }
            }
        }
    }


    // MARK: - CLLocationManagerDelegate

    func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
        print("Location authorization changed to: \(status.rawValue)")

        switch status {
        case .authorizedWhenInUse, .authorizedAlways:
            print("Location authorized, starting updates...")
            locationManager.startUpdatingLocation()
        case .denied, .restricted:
            print("Location permission denied or restricted")
            DispatchQueue.main.async { [weak self] in
                self?.showLocationUnavailableAlert()
            }
        case .notDetermined:
            print("Location authorization not determined yet")
        @unknown default:
            print("Unknown location authorization status")
        }
    }


    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let newLocation = locations.last {
            currentLocation = newLocation
            print("User's current location: \(newLocation.coordinate.latitude), \(newLocation.coordinate.longitude)")

            // Stop updating to save battery after first location
            locationManager.stopUpdatingLocation()

            // If we're currently viewing listings, refresh with location
            let selected = SearchCategory.allCases[filterControl.selectedSegmentIndex]
            if selected == .listings {
                filterListingsByDistance(distanceSlider.value)
            }
        }
    }


    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location error: \(error.localizedDescription)")

        // Load all listings on error
        DispatchQueue.main.async { [weak self] in
            self?.loadAllListings()
        }
    }
}
