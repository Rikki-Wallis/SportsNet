//
//  MessageTextField.swift
//  SportsNet
//
//  Created by Rikki on 22/10/2025.
//

import UIKit

class MessageTextField: UITextField {

    //MARK: - Class Attributes

    /// Defines the padding insets for the text within the field.
    private let padding = UIEdgeInsets(top: 10, left: 16, bottom: 10, right: 16)


    //MARK: - Initialization

    override init(frame: CGRect) {
        super.init(frame: frame)
        configure()
    }


    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        configure()
    }


    //MARK: - Configuration

    /// Sets the default appearance and behavior properties for the text field.
    private func configure() {
        backgroundColor = UIColor(white: 0.95, alpha: 1.0)
        placeholder = "Type a message..."
        font = UIFont.systemFont(ofSize: 16)
        textColor = .label
        layer.cornerRadius = 20
        layer.masksToBounds = true
        returnKeyType = .send
        autocorrectionType = .yes
        spellCheckingType = .yes
        clearButtonMode = .whileEditing
    }


    //MARK: - Text Padding Overrides

    /// Applies padding to the content area for non-editing text display.
    override func textRect(forBounds bounds: CGRect) -> CGRect {
        return bounds.inset(by: padding)
    }


    /// Applies padding to the content area for editing text.
    override func editingRect(forBounds bounds: CGRect) -> CGRect {
        return bounds.inset(by: padding)
    }


    /// Applies padding to the placeholder text.
    override func placeholderRect(forBounds bounds: CGRect) -> CGRect {
        return bounds.inset(by: padding)
    }
}
