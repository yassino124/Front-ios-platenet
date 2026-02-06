//
//  DesignSystem.swift
//  FoodReelsApp
//
//  Created by mohamed yassine ouertani on 5/11/2025.
//

import SwiftUI

struct AppColors {
    static let primary = Color(red: 1.0, green: 0.4, blue: 0.1) // Orange
    static let primaryDark = Color(red: 0.9, green: 0.3, blue: 0.1)
    static let secondary = Color(red: 0.2, green: 0.8, blue: 0.6) // Vert
    static let accent = Color(red: 0.9, green: 0.2, blue: 0.5) // Rose
    static let background = Color(.systemBackground)
    static let cardBackground = Color(.secondarySystemBackground)
}

struct AppGradients {
    static let main = LinearGradient(
        colors: [AppColors.primary, AppColors.accent],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
    
    static let premium = LinearGradient(
        colors: [Color(red: 1.0, green: 0.8, blue: 0.0), Color(red: 1.0, green: 0.4, blue: 0.0)],
        startPoint: .leading,
        endPoint: .trailing
    )
}
