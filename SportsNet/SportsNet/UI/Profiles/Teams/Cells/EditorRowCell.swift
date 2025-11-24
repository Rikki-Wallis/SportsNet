//
//  EditorRowCell.swift
//  SportsNet
//
//  Created by Rikki on 5/11/2025.
//

import UIKit

class EditorRowCell: UITableViewCell {

    // MARK: - Class Attributes

    static let reuseIdentifier = "EditorRowCell"

    private var row: FormationRow?
    var onRowUpdated: ((FormationRow) -> Void)?


    // MARK: - UI Elements

    private let nameTextField: UITextField = {
        let textField = UITextField()
        textField.font = .systemFont(ofSize: 16)
        textField.placeholder = "Enter row name"
        return textField
    }()

    private let playerSlotTextField: UITextField = {
        let textField = UITextField()
        textField.font = .systemFont(ofSize: 14)
        textField.placeholder = "Enter slot number"
        textField.keyboardType = .numberPad
        return textField
    }()


    // MARK: - Initialization

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)

        // Add UI Elements to content view
        contentView.addSubview(nameTextField)
        contentView.addSubview(playerSlotTextField)

        // Set up constraints
        nameTextField.translatesAutoresizingMaskIntoConstraints = false
        playerSlotTextField.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            nameTextField.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            nameTextField.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            nameTextField.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),

            playerSlotTextField.topAnchor.constraint(equalTo: nameTextField.bottomAnchor, constant: 8),
            playerSlotTextField.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            playerSlotTextField.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            playerSlotTextField.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12)
        ])

        // Set up listener to track changes in the name and player slots
        nameTextField.addTarget(self, action: #selector(onRowNameChanged), for: .editingChanged)
        playerSlotTextField.addTarget(self, action: #selector(onPlayerSlotChanged), for: .editingChanged)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Configuration

    /// Configures the cell to display and edit the details of a specific formation row.
    ///
    /// - Parameter row: The `FormationRow` object to display and bind changes to.
    func configure(with row: FormationRow) {
        self.row = row
        nameTextField.text = row.name
        // Display the number of player slots as a string
        playerSlotTextField.text = "\(row.playerSlots)"

        // Ensure the player slot field is editable
        playerSlotTextField.isUserInteractionEnabled = true
    }


    // MARK: - Action Handlers

    /// Updates the row name in the local model and calls the update handler when the text field changes.
    @objc private func onRowNameChanged() {
        guard var row = row else { return }

        // Update row name with the new value from the text field
        row.name = nameTextField.text ?? ""
        onRowUpdated?(row)
    }


    /// Updates the number of player slots in the local model and calls the update handler when the text field changes.
    @objc private func onPlayerSlotChanged() {
        guard var row = row else { return }

        // Attempt to convert the text field content to an integer for playerSlots
        if let newSlotValue = Int(playerSlotTextField.text ?? "") {
            row.playerSlots = newSlotValue
            onRowUpdated?(row)
        }
    }
}
