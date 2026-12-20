// ⌘
//  TinyStockCore/Models/AppearanceMode.swift
//
//  Propósito: Modo de aparência do app: segue o dispositivo (padrão), sempre claro ou sempre escuro.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-12-20.
// ⌘

import SwiftUI

public enum AppearanceMode: String, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    public static let storageKey = "app.appearanceMode"
    public static let defaultMode: AppearanceMode = .system

    public var id: String { rawValue }

    /// `nil` deixa o sistema decidir.
    public var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    public var title: String {
        // Chave numa constante: interpolar direto no LocalizationValue vira formato ("%@").
        let key = "settings.appearance.mode.\(rawValue)"
        return String(localized: String.LocalizationValue(key), bundle: .tinyStockCore)
    }

    public var systemImage: String {
        switch self {
        case .system: "iphone"
        case .light: "sun.max.fill"
        case .dark: "moon.fill"
        }
    }
}
