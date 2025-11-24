import UIKit

final class NotificationsViewController: UIViewController {

    // MARK: - Class Attributes

    private var listingsViewController: UITableViewController?
    private var teamInvitesViewController: UITableViewController?


    // MARK: - UI Elements

    private let segmentedControl: UISegmentedControl = {
        let control = UISegmentedControl(items: ["Listings", "Team Invites"])
        control.selectedSegmentIndex = 0
        return control
    }()


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        // Configure view controller appearance
        title = "Notifications"
        view.backgroundColor = .systemBackground

        // Set up the segmented control in the navigation bar
        setupSegmentedControl()

        // Initialize and place the child view controllers
        embedChildViewControllers()
    }


    // MARK: - View Setup

    /// Configures the segmented control and places it in the navigation item's title view.
    private func setupSegmentedControl() {
        segmentedControl.addTarget(self, action: #selector(segmentedControlChanged(_:)), for: .valueChanged)
        navigationItem.titleView = segmentedControl
    }


    /// Instantiates and embeds the child table view controllers into the main view.
    private func embedChildViewControllers() {
        // Embed the Listings View Controller
        listingsViewController = ListingNotificationsTableViewController()
        guard let listingsVC = listingsViewController else { return }
        addChild(listingsVC)
        listingsVC.view.frame = view.bounds
        view.addSubview(listingsVC.view)
        listingsVC.didMove(toParent: self)

        // Embed the Team Invites View Controller
        teamInvitesViewController = TeamInvitesTableViewController()
        guard let teamInvitesVC = teamInvitesViewController else { return }
        addChild(teamInvitesVC)
        teamInvitesVC.view.frame = view.bounds
        view.addSubview(teamInvitesVC.view)
        teamInvitesVC.didMove(toParent: self)

        // Listings is the default selection, so hide team invites initially
        teamInvitesVC.view.isHidden = true
    }


    // MARK: - Segmented Control Action

    /// Toggles the visibility of the child view controllers when the segmented control value changes.
    ///
    /// - Parameter sender: The `UISegmentedControl` that triggered the action.
    @objc private func segmentedControlChanged(_ sender: UISegmentedControl) {
        // Determine which view to show
        let isListingsSelected = sender.selectedSegmentIndex == 0

        // Toggle visibility
        listingsViewController?.view.isHidden = !isListingsSelected
        teamInvitesViewController?.view.isHidden = isListingsSelected
    }
}
