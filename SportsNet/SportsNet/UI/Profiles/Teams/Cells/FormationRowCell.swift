//
//  FormationLineCell.swift
//  SportsNet
//
//  Created by Rikki on 5/11/2025.
//
import UIKit

protocol FormationLineCellDelegate: AnyObject {
    func didSelectPlayersToMove(_ players: [User], fromRow: FormationRow)
    func addPlayerTapped(forRow row: FormationRow)
    func formationEditorDidUpdate(_ formation: Formation, teamID: String)
}

class FormationLineCell: UITableViewCell, UICollectionViewDataSource, UICollectionViewDelegate {

    // MARK: - Class Attributes

    static let reuseIdentifier = "FormationLineCell"

    private var collectionView: UICollectionView!
    public var players: [User] = []

    // "+" button
    private let addPlayerButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("+", for: .normal)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    weak var delegate: FormationLineCellDelegate?
    var row: FormationRow!


    // MARK: - Initialization

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupCollectionView()
        setupUI()
    }


    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupCollectionView()
        setupUI()
    }


    // MARK: - Helper Methods

    /// Clears the locally stored players and reloads the collection view.
    func reset() {
        self.players = []
        collectionView.reloadData()
    }


    /// Configures the layout and properties of the horizontal collection view used to display players.
    private func setupCollectionView() {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.itemSize = CGSize(width: 60, height: 80)
        layout.minimumInteritemSpacing = 8
        layout.sectionInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)

        collectionView = UICollectionView(frame: .zero, collectionViewLayout: layout)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        collectionView.register(UserCell.self, forCellWithReuseIdentifier: UserCell.reuseIdentifier)
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.backgroundColor = .clear
        collectionView.showsHorizontalScrollIndicator = false
    }


    /// Sets up the constraints and view hierarchy for the collection view and the add button.
    private func setupUI() {
        contentView.addSubview(collectionView)
        contentView.addSubview(addPlayerButton)

        NSLayoutConstraint.activate([
            collectionView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor, constant: 0),
            collectionView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            collectionView.heightAnchor.constraint(equalToConstant: 100),

            addPlayerButton.topAnchor.constraint(equalTo: collectionView.bottomAnchor, constant: 8),
            addPlayerButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            addPlayerButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -8)
        ])

        addPlayerButton.addTarget(self, action: #selector(addPlayerTapped), for: .touchUpInside)
    }


    /// Configures the cell with a formation row and loads the players asynchronously.
    ///
    /// - Parameters:
    ///   - row: The `FormationRow` containing the list of player IDs for this line.
    ///   - mode: The current `ClubProfileMode` to determine if the add button should be visible.
    func configure(with row: FormationRow, mode: ClubProfileMode) {
        self.row = row

        // Show/hide the "+" button depending on editor status
        addPlayerButton.isHidden = (mode == .viewer)

        // Clear old players before fetching new data
        self.players = []
        self.collectionView.reloadData()

        // Fetch players asynchronously based on the IDs in the row
        FirestoreManager.shared.fetchDocuments(from: Fetch.users, withIDs: row.players, as: User.self) { [weak self] result in
            switch result {
            case .success(let users):
                self?.players = users
                self?.collectionView.reloadData()
            case .failure(let error):
                print("Error fetching players: \(error)")
            }
        }
    }


    // MARK: - Actions

    /// Notifies the delegate that the add player button was tapped for the current row.
    @objc private func addPlayerTapped() {
        delegate?.addPlayerTapped(forRow: row)
    }


    // MARK: - UICollectionViewDataSource

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return players.count
    }


    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let user = players[indexPath.row]
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: UserCell.reuseIdentifier, for: indexPath) as! UserCell
        cell.configure(with: user, displayHandle: true)
        return cell
    }
}
