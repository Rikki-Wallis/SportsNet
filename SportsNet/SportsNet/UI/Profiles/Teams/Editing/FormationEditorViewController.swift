import UIKit

protocol FormationEditorDelegate: AnyObject {
    func formationEditorDidUpdate(_ formation: Formation, teamID: String)
}

class FormationEditorViewController: UITableViewController {

    // MARK: - Properties

    var formation: Formation!
    var teamID: String!
    weak var delegate: FormationEditorDelegate?

    private var editableRows: [FormationRow] = []


    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Edit Formation"

        tableView.register(EditorRowCell.self, forCellReuseIdentifier: EditorRowCell.reuseIdentifier)
        tableView.tableFooterView = UIView()

        editableRows = formation.rows

        // Set up the Save button in the navigation bar
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .save,
            target: self,
            action: #selector(saveTapped)
        )

        // Set up the Add Row button in the navigation bar
        let addButton = UIBarButtonItem(
            barButtonSystemItem: .add,
            target: self,
            action: #selector(addRowTapped)
        )
        navigationItem.leftBarButtonItem = addButton

        // Enable editing mode for the table view
        tableView.isEditing = true
        tableView.allowsSelectionDuringEditing = true
    }


    /// Handles the Save button tap, moves all players to the bench, updates the formation,
    /// notifies the delegate, and pops the view controller.
    @objc private func saveTapped() {
        // Prepare data before saving by moving all players to the bench row
        movePlayersToBench()

        formation.rows = editableRows
        delegate?.formationEditorDidUpdate(formation, teamID: teamID)
        navigationController?.popViewController(animated: true)
    }


    // MARK: - Add Row

    /// Creates a new `FormationRow` and inserts it just before the "Bench" row.
    @objc private func addRowTapped() {
        // Create a new default row
        let newRow = FormationRow(name: "New Row", playerSlots: 5, players: [])

        // Insert new row before the bench (bench should always be the last row)
        if let benchIndex = editableRows.firstIndex(where: { $0.name == "Bench" }) {
            editableRows.insert(newRow, at: benchIndex)
        } else {
            editableRows.append(newRow)
        }

        tableView.reloadData()

        // Persist the formation changes immediately
        saveFormationToFirestore()
    }


    // MARK: - Remove Row

    /// Removes a row at a specific index, moving any players in that row to the "Bench" before deletion.
    ///
    /// The "Bench" row cannot be deleted.
    ///
    /// - Parameter index: The index of the row to remove.
    private func removeRow(at index: Int) {
        // Do not allow deleting the Bench row
        if editableRows[index].name == "Bench" {
            print("Cannot delete Bench row")
            return
        }

        // Move players from this row to the bench before deleting
        let playersToMove = editableRows[index].players

        if !playersToMove.isEmpty {
            if let benchIndex = editableRows.firstIndex(where: { $0.name == "Bench" }) {
                // Add players to bench, ensuring uniqueness
                var benchPlayers = Set(editableRows[benchIndex].players)
                benchPlayers.formUnion(playersToMove)
                editableRows[benchIndex].players = Array(benchPlayers)
                print("Moved \(playersToMove.count) players to bench before deleting row")
            }
        }

        editableRows.remove(at: index)
        tableView.reloadData()

        // Persist the formation changes immediately
        saveFormationToFirestore()
    }


    // MARK: - Roerdering rows

    /// Determines if a row can be moved. The "Bench" row cannot be moved.
    override func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool {
        return editableRows[indexPath.row].name != "Bench"
    }


    /// Handles moving a row in the data source, preventing rows from being moved below the "Bench" row.
    override func tableView(_ tableView: UITableView, moveRowAt sourceIndexPath: IndexPath, to destinationIndexPath: IndexPath) {
        let benchIndex = editableRows.firstIndex { $0.name == "Bench" } ?? editableRows.count - 1

        // Prevent moving any row below the Bench
        var destination = destinationIndexPath.row
        if destination >= benchIndex {
            destination = benchIndex - 1
        }

        let movedRow = editableRows.remove(at: sourceIndexPath.row)
        editableRows.insert(movedRow, at: destination)

        // Persist the formation changes immediately
        saveFormationToFirestore()
    }


    // MARK: - Move Players to Bench

    /// Collects all unique players from all rows, clears all rows except "Bench", and places all unique players into the "Bench" row.
    private func movePlayersToBench() {
        var allPlayers: [String] = []

        // Collect all players from each row
        for row in editableRows {
            allPlayers.append(contentsOf: row.players)
        }

        // Remove duplicates to get a list of unique players
        let uniquePlayers = Array(Set(allPlayers))

        print("Moving \(uniquePlayers.count) unique players to bench")

        // Clear all players from non-bench rows
        for i in 0..<editableRows.count {
            if editableRows[i].name != "Bench" {
                editableRows[i].players.removeAll()
            }
        }

        // Find the "Bench" row and set it to contain all unique players
        if let benchRowIndex = editableRows.firstIndex(where: { $0.name == "Bench" }) {
            editableRows[benchRowIndex].players = uniquePlayers
            print("Bench now has \(uniquePlayers.count) players")
        } else {
            print("Warning: No Bench row found")
        }
    }


    // MARK: - Swipe to delete

    /// Determines if a row can be edited (deleted). Only non-"Bench" rows can be deleted.
    override func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        return editableRows[indexPath.row].name != "Bench"
    }


    /// Handles the delete action when the swipe-to-delete button is tapped.
    override func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            removeRow(at: indexPath.row)
        }
    }


    // MARK: - TableView DataSource

    override func numberOfSections(in tableView: UITableView) -> Int { 1 }


    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return editableRows.count
    }


    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: EditorRowCell.reuseIdentifier,
            for: indexPath
        ) as? EditorRowCell else {
            return UITableViewCell()
        }

        let row = editableRows[indexPath.row]
        cell.configure(with: row)

        // Handle updates to the row data from within the cell (e.g., name or slots changed)
        cell.onRowUpdated = { [weak self] updatedRow in
            self?.editableRows[indexPath.row] = updatedRow
            // Save to Firestore whenever a row is updated
            self?.saveFormationToFirestore()
        }

        // Remove any existing delete buttons to avoid duplicates during cell reuse
        cell.contentView.subviews.forEach { subview in
            if subview is UIButton {
                subview.removeFromSuperview()
            }
        }

        return cell
    }


    /// A dummy action used for a potential internal button in a cell, currently not used but kept in case of future changes.
    @objc private func deleteRowTapped(_ sender: UIButton) {
        removeRow(at: sender.tag)
    }


    // MARK: - Save to Firestore

    /// Updates the formation object with the current editable rows and saves the formation to Firestore.
    private func saveFormationToFirestore() {
        // Update the formation with current editable rows
        formation.rows = editableRows
        formation.timestamp = Date() // Update timestamp

        // Use the Firestore Manager to update the formation document within the subcollection
        FirestoreManager.shared.updateSubCollection(
            parentCollection: Fetch.teams,
            documentID: teamID ?? "",
            subCollection: "formation",
            data: formation
        ) { error in
            if let error = error {
                print("Error saving formation to Firestore: \(error.localizedDescription)")
            } else {
                print("Formation successfully saved to Firestore.")
            }
        }
    }
}
