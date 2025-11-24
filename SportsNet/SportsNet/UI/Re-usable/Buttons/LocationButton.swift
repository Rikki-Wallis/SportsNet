//
//  LocationButton.swift
//  SportsNet
//
//  Created by Rikki on 14/10/2025.
//

import UIKit

class LocationButton: UIButton {

    // MARK: - Class Attributes

    /// The currently selected `Location` object.
    /// Updates the button's title when set.
    var selectedLocation: Location? {
        didSet {
            updateButtonTitle()
        }
    }

    /// Optional callback executed when a new location is selected in the picker.
    var onLocationSelected: ((Location) -> Void)?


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

    /// Configures the initial appearance and behavior of the button.
    private func setupUI() {
        setTitle("Pick Location", for: .normal)
        setTitleColor(.systemBlue, for: .normal)
        backgroundColor = .systemGray6
        layer.cornerRadius = 8
        // Attach the action method
        addTarget(self, action: #selector(buttonTapped), for: .touchUpInside)
    }


    /// Updates the button's title based on whether a location is currently selected.
    private func updateButtonTitle() {
        if let location = selectedLocation {
            setTitle(location.name, for: .normal)
        } else {
            setTitle("Pick Location", for: .normal)
        }
    }


    // MARK: - Public Methods

    /// Resets the currently selected location, clearing the button title.
    func resetLocation() {
        selectedLocation = nil
    }


    // MARK: - Actions

    /// Presents the `LocationPickerViewController` when the button is tapped.
    @objc private func buttonTapped() {
        let pickerVC = LocationPickerViewController()
        
        // Handle the location selection from the picker
        pickerVC.onLocationSelected = { [weak self] location in
            self?.selectedLocation = location
            self?.onLocationSelected?(location)
        }

        // Find the top-most view controller to present the picker
        if let topVC = self.locationViewController {
            topVC.present(pickerVC, animated: true)
        }
    }
}

// NOTE: Assuming `locationViewController` is a helper property available in the class or via an extension to find the nearest UIViewController.
