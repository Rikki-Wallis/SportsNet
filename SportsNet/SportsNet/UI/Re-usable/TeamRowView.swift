//
//  TeamRowView.swift
//  SportsNet
//

import UIKit

// MARK: - Delegate Protocol

/// Protocol for a class to respond to interactions within the `TeamRowView`.
protocol TeamRowViewDelegate: AnyObject {
    /// Notifies the delegate that the Add User button was tapped.
    ///
    /// - Parameter availableFriends: An optional list of friends to pass to the picker, overriding the default fetch.
    func didTapAddUser(availableFriends: [User]?)
    
    /// Notifies the delegate that a user/player cell was selected.
    ///
    /// - Parameter user: The `User` object corresponding to the selected cell.
    func didSelectUser(_ user: User)
}


// MARK: - Class

class TeamRowView: UIView, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {
    
    // MARK: - Class Attributes
    
    weak var delegate: TeamRowViewDelegate?
    
    /// The array of players currently displayed in the collection view.
    var players: [User] = []
    
    /// The set of player IDs currently marked as "selected" (e.g., has a border).
    var selectedPlayers: Set<String> = []
    
    var handleColor: UIColor = .label
    var showAddButton: Bool = true
    
    /// Optional list of users to be used by the friend picker instead of fetching default friends.
    var availableFriends: [User]?
    
    // Define layout
    private let collectionView: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumLineSpacing = 12
        layout.sectionInset = UIEdgeInsets(top: 8, left: 12, bottom: 8, right: 12)
        return UICollectionView(frame: .zero, collectionViewLayout: layout)
    }()
    
    
    // MARK: - Initializers
    
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    
    // MARK: - Setup UI
    
    /// Configures the collection view, its constraints, and registers the necessary cell types.
    private func setupUI() {
        // Add subviews and remove auto resizing
        addSubview(collectionView)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        
        // Configure constraints
        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: topAnchor),
            collectionView.bottomAnchor.constraint(equalTo: bottomAnchor),
            collectionView.leadingAnchor.constraint(equalTo: leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: trailingAnchor),
            collectionView.heightAnchor.constraint(equalToConstant: 100)
        ])
        
        // Delegate and registration
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(UserCell.self, forCellWithReuseIdentifier: UserCell.reuseIdentifier)
        if showAddButton {
            collectionView.register(AddPlayerCell.self, forCellWithReuseIdentifier: AddPlayerCell.reuseIdentifier)
        }
        collectionView.backgroundColor = .clear
    }
    
    
    // MARK: - Data Management
    
    /// Updates the list of players displayed in the row and reloads the collection view.
    ///
    /// - Parameter newPlayers: The new array of `User` objects to display.
    func updatePlayers(_ newPlayers: [User]) {
        self.players = newPlayers
        collectionView.reloadData()
    }
    
    
    /// Updates the row to display only a subset of players who are currently selected.
    ///
    /// This method filters an array of all possible players against a set of selected IDs.
    ///
    /// - Parameters:
    ///   - allPlayers: The complete list of available players.
    ///   - selectedIDs: The set of IDs corresponding to players that should be displayed.
    func updateWithSelectedPlayers(_ allPlayers: [User], selectedIDs: Set<String>) {
        // Filter the list to display only selected players
        self.players = allPlayers.filter { selectedIDs.contains($0.id ?? "") }
        self.selectedPlayers = selectedIDs
        collectionView.reloadData()
        print("updateWithSelectedPlayers - showing \(self.players.count) of \(allPlayers.count) players")
    }
    
    
    /// Sets the initial selection state of players using an array of player IDs.
    ///
    /// - Parameter playerIDs: An array of player ID strings to mark as selected.
    func setSelectedPlayers(_ playerIDs: [String]) {
        self.selectedPlayers = Set(playerIDs)
        collectionView.reloadData()
        print("setSelectedPlayers called with: \(playerIDs)")
        print("selectedPlayers now contains: \(selectedPlayers)")
    }
    
    
    /// Returns the currently selected players as an array of `User` objects.
    ///
    /// - Returns: An array of `User` objects that are currently selected.
    func getSelectedUsers() -> [User] {
        // Filter the current player list to find the full User objects that are selected
        let selected = players.filter { selectedPlayers.contains($0.id ?? "") }
        print("getSelectedUsers returning: \(selected.count) users")
        return selected
    }
    
    
    /// Forces the collection view to reload its data.
    func refresh() {
        print("refresh() called")
        collectionView.reloadData()
    }
    
    
    // MARK: - Actions
    
    /// Notifies the delegate when the Add Player button is tapped.
    @objc private func addButtonTapped() {
        delegate?.didTapAddUser(availableFriends: availableFriends)
    }
    
    
    // MARK: - Collection View Data Source
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        if showAddButton {
            // Player cells + one Add button cell
            return players.count + 1
        } else {
            return players.count
        }
    }
    
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        
        if showAddButton {
            // Render the Add button cell at the end
            if indexPath.item == players.count {
                let cell = collectionView.dequeueReusableCell(withReuseIdentifier: AddPlayerCell.reuseIdentifier, for: indexPath) as! AddPlayerCell
                cell.addButton.addTarget(self, action: #selector(addButtonTapped), for: .touchUpInside)
                return cell
                
            } else {
                let cell = collectionView.dequeueReusableCell(withReuseIdentifier: UserCell.reuseIdentifier, for: indexPath) as! UserCell
                let player = players[indexPath.item]
                
                // Check if this player is selected
                let isSelected = selectedPlayers.contains(player.id ?? "")
                cell.configure(with: player, displayHandle: false, handleColor: handleColor)
                
                return cell
            }
        // Player cells only
        } else {
            let cell = collectionView.dequeueReusableCell(withReuseIdentifier: UserCell.reuseIdentifier, for: indexPath) as! UserCell
            let player = players[indexPath.item]
            cell.configure(with: player, displayHandle: false, handleColor: handleColor)
            return cell
        }
    }
    
    
    // MARK: - Collection View Delegate
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        return
    }
    
    
    // MARK: - Flow Layout
    
    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return CGSize(width: 60, height: 80)
    }
}
