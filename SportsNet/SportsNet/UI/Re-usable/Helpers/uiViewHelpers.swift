//
//  uiViewHelpers.swift
//  SportsNet
//
//  Created by Rikki on 14/10/2025.
//
import UIKit

extension UIView {
    var locationViewController: UIViewController? {
        var responder: UIResponder? = self
        while let next = responder?.next {
            if let vc = next as? UIViewController {
                return vc
            }
            responder = next
        }
        return nil
    }
}
