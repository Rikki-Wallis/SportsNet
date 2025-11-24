//
//  SearchCategory.swift
//  SportsNet
//
//  Created by Rikki on 1/11/2025.
//

import MapKit

enum SearchCategory: String, CaseIterable {
    case athletes = "Athletes"
    case clubs = "Clubs"
    case listings = "Listings"
}

struct SearchFilter {
    var category: SearchCategory
    var distance: Double? // in km
    var location: CLLocation?
}

