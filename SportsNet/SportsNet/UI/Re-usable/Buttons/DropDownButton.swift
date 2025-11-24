//
//  DropDownButton.swift
//  SportsNet
//
//  Created by Rikki on 10/10/2025.
//

import UIKit

// MARK: - Delegate Protocol

/// Protocol defining the requirement for objects that can be displayed in a dropdown menu.
public protocol DropdownDisplayable {
    var displayName: String {get}
}


// MARK: - Dropdown Button

/// A custom `UIButton` that presents a UIMenu for selecting an item from a list of `DropdownDisplayable` objects.
class DropdownButton <T: DropdownDisplayable>: UIButton {

    // MARK: - Class Attributes

    public var items: [T] = []
    public var onSelect: ((T) -> Void)?
    public var selectedItem: T?


    // MARK: - Configuration

    /// Configures the button with a default title, the list of selectable items, and a selection handler.
    ///
    /// This method sets up the button's appearance and creates the `UIMenu` actions based on the provided items.
    ///
    /// - Parameters:
    ///   - title: The default title to display on the button.
    ///   - items: An array of objects conforming to `DropdownDisplayable` to be used as menu options.
    ///   - onSelect: A closure executed when an item is selected from the menu.
    func configure(title: String, items: [T], onSelect: @escaping (T) -> Void) {
        self.items = items
        self.onSelect = onSelect

        // Set button settings
        self.setTitle("\(title) v", for: .normal)
        self.setTitleColor(.label, for: .normal)
        self.contentHorizontalAlignment = .trailing
        self.showsMenuAsPrimaryAction = true
        self.setContentHuggingPriority(.required, for: .horizontal)

        // Create UIAction objects from the list of items
        let actions = items.map {item in
            UIAction(title: item.displayName, handler: { [weak self] _ in
                // Update button title and trigger the selection handler
                self?.selectedItem = item
                self?.setTitle("\(item.displayName) v", for: .normal)
                onSelect(item)
            })
        }

        // Assign the menu to the button
        self.menu = UIMenu(title: "", children: actions)
    }


    /// Clears the current selection and resets the button title to the default.
    ///
    /// - Parameter defaultTitle: The title to display after clearing the selection.
    func clearSelection(defaultTitle: String) {
        selectedItem = nil
        setTitle("\(defaultTitle) v", for: .normal)
    }
}
