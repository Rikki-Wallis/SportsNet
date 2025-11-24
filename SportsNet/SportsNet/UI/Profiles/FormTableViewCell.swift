//
//  FormTableViewCell.swift
//  SportsNet
//
//  Created by Rikki on 8/10/2025.
//
import UIKit

// MARK: - Delegate Protocol

protocol FormTableViewDelegate: AnyObject {
    /// Notifies the delegate that the field value in the cell has been updated.
    ///
    /// - Parameters:
    ///   - cell: The `FormTableViewCell` that triggered the update.
    ///   - updatedModel: The `EditProfileFormModel` containing the new value.
    func formTableViewCell(_ cell: FormTableViewCell, didUpdateField updatedModel: EditProfileFormModel)
}

class FormTableViewCell: UITableViewCell {

    // MARK: - Class Attributes

    static let identifier = "FormTableViewCell"
    public weak var delegate: FormTableViewDelegate?
    private var model: EditProfileFormModel?

    private let formLabel: UILabel = {
        let label = UILabel()
        label.textColor = .label
        label.numberOfLines = 1
        return label
    }()

    let field: UITextField = {
        let field = UITextField()
        field.returnKeyType = .done
        return field
    }()


    // MARK: - Initializers

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        clipsToBounds = true
        contentView.addSubview(formLabel)
        contentView.addSubview(field)
        // Set up delegate and target for real-time updates
        field.delegate = self
        field.addTarget(self, action: #selector(textFieldDidChange(_:)), for: .editingChanged)
    }


    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }


    // MARK: - Configuration

    /// Configures the cell with data from an edit profile form model.
    ///
    /// - Parameter model: The data model containing the label, placeholder, and current value.
    public func configure(with model: EditProfileFormModel) {
        self.model = model
        formLabel.text = model.label
        field.placeholder = model.placeholder
        field.text = model.value
    }


    // MARK: - Lifecycle

    override func prepareForReuse() {
        super.prepareForReuse()
        formLabel.text = nil
        field.placeholder = nil
        field.text = nil
    }


    override func layoutSubviews() {
        super.layoutSubviews()
        // Layout the label to take up one-third of the width
        formLabel.frame = CGRect(x: 5, y: 0, width: contentView.frame.size.width/3, height: contentView.frame.size.height)
        // Layout the text field to fill the remaining space
        field.frame = CGRect(x: formLabel.frame.maxX + 5, y: 0, width: contentView.frame.size.width - 10 - formLabel.frame.size.width, height: contentView.frame.size.height)
    }


    // MARK: - Actions

    /// Updates the associated data model and notifies the delegate whenever the text field content changes.
    ///
    /// - Parameter textField: The text field that was edited.
    @objc private func textFieldDidChange(_ textField: UITextField) {
        model?.value = textField.text
        guard let model = model else { return }
        delegate?.formTableViewCell(self, didUpdateField: model)
    }
}


// MARK: - UITextFieldDelegate

extension FormTableViewCell: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        // Dismiss the keyboard when the 'Done' key is pressed
        textField.resignFirstResponder()
        return true
    }
}
