//
//  AddPlayerCell.swift
//  SportsNet
//
//  Created by Rikki on 9/10/2025.
//

import UIKit

class AddPlayerCell: UICollectionViewCell {
    // MARK: - Class Variables
    static let reuseIdentifier = "AddPlayerCell"
    
    // UI elements
    let addButton = UIButton()
    let blankLabel = UILabel()
    
    // MARK: - Initialise
    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    // MARK: - Configure UI
    private func setupUI() {
        // Add button to subview and turn off auto resizing
        contentView.addSubview(addButton)
        addButton.translatesAutoresizingMaskIntoConstraints = false
        
        // Configure button settings
        addButton.setTitle("+", for: .normal)
        addButton.setTitleColor(.systemBackground, for: .normal)
        addButton.layer.cornerRadius = 20
        addButton.backgroundColor = .label
        
        // Configure blanck label
        contentView.addSubview(blankLabel)
        blankLabel.text = "l"
        blankLabel.textColor = .systemBackground
        blankLabel.translatesAutoresizingMaskIntoConstraints = false
        
        // Configure constraints
        NSLayoutConstraint.activate([
            addButton.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            addButton.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 6),
            addButton.widthAnchor.constraint(equalToConstant: 44),
            addButton.heightAnchor.constraint(equalToConstant: 44),
            
            blankLabel.topAnchor.constraint(equalTo: addButton.bottomAnchor, constant: 4),
            blankLabel.centerXAnchor.constraint(equalTo: contentView.centerXAnchor),
            blankLabel.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor),
        ])
    }
    
    // MARK: - Actions
    @objc func addButtonTapped() { }
    
}
