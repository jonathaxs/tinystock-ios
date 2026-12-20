// Proposito: Definir as cores de destaque disponiveis e sua persistencia.
// Created by Jonathas Motta (@jonathaxs) on 2026-09-19.

import Foundation
import SwiftUI

public enum AppAccentColor: String, CaseIterable, Sendable {
    case cyan
    case green
    case blue
    case purple
    case red
    case orange
    case yellow
    case pink

    public static let storageKey = "app.accentColor"
    public static let defaultColor: AppAccentColor = .cyan

    public var localizedName: String {
        switch self {
        case .green: String(localized: "color.green", bundle: .tinyStockCore)
        case .blue: String(localized: "color.blue", bundle: .tinyStockCore)
        case .purple: String(localized: "color.purple", bundle: .tinyStockCore)
        case .red: String(localized: "color.red", bundle: .tinyStockCore)
        case .orange: String(localized: "color.orange", bundle: .tinyStockCore)
        case .yellow: String(localized: "color.yellow", bundle: .tinyStockCore)
        case .cyan: String(localized: "color.cyan", bundle: .tinyStockCore)
        case .pink: String(localized: "color.pink", bundle: .tinyStockCore)
        }
    }
}

extension AppAccentColor {
    /// Cor do sistema correspondente; usada no app e nos widgets.
    public var color: Color {
        switch self {
        case .green: .green
        case .blue: .blue
        case .purple: .purple
        case .red: .red
        case .orange: .orange
        case .yellow: .yellow
        case .cyan: .cyan
        case .pink: .pink
        }
    }
}
