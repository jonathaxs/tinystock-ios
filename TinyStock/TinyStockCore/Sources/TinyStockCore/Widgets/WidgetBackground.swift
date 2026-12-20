// ⌘
//  TinyStockCore/Widgets/WidgetBackground.swift
//
//  Propósito: Fundo dos widgets escolhido em Ajustes > Widgets: o padrão do sistema, a cor de destaque
//             ou uma cor personalizada. Guardado no App Group para a extensão ler. Mesmo modelo do Gym Nutshell.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-12-20.
// ⌘

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Modos de fundo dos widgets.
public enum WidgetBackgroundMode: String, Codable, Sendable, CaseIterable, Identifiable {
    case system    // Fundo padrão do sistema (claro ou escuro)
    case accent    // Cor de destaque do app
    case custom    // Cor escolhida no seletor de cores

    public var id: String { rawValue }

    public var title: String {
        String(localized: String.LocalizationValue("widgets.background.mode." + rawValue), bundle: .tinyStockCore)
    }

    public var footer: String {
        String(localized: String.LocalizationValue("widgets.background.footer." + rawValue), bundle: .tinyStockCore)
    }
}

/// Cor personalizada em RGBA, que dá para guardar em JSON.
public struct WidgetBackground: Codable, Sendable, Equatable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// Azul padrão do seletor antes de a pessoa escolher outra cor.
    public static let defaultCustom = WidgetBackground(red: 0.0, green: 0.478, blue: 1.0)

    public var color: Color {
        Color(red: red, green: green, blue: blue)
    }

    #if canImport(UIKit)
    public init(color: Color) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        self.init(red: Double(r), green: Double(g), blue: Double(b))
    }
    #endif

    /// Branco em fundo escuro, preto em fundo bem claro (luminância perceptual, Rec. 601).
    public var contrastingForegroundColor: Color {
        let luminance = 0.299 * red + 0.587 * green + 0.114 * blue
        return luminance > 0.6 ? .black : .white
    }

    /// Mais clara em cima à esquerda e mais escura embaixo à direita, como os widgets do sistema.
    public var gradient: LinearGradient {
        let light = 0.18, dark = 0.30
        let lighter = Color(red: red + (1 - red) * light, green: green + (1 - green) * light, blue: blue + (1 - blue) * light)
        let darker = Color(red: red * (1 - dark), green: green * (1 - dark), blue: blue * (1 - dark))
        return LinearGradient(colors: [lighter, darker], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

public enum WidgetBackgroundStore {

    public static let modeKey = "widget.background.mode"
    public static let colorKey = "widget.background.color"

    /// Padrão: fundo do sistema, como os widgets novos do Gym Nutshell.
    public static func loadMode(from defaults: UserDefaults = WidgetSnapshotStore.defaults) -> WidgetBackgroundMode {
        defaults.string(forKey: modeKey).flatMap(WidgetBackgroundMode.init(rawValue:)) ?? .system
    }

    public static func saveMode(_ mode: WidgetBackgroundMode, to defaults: UserDefaults = WidgetSnapshotStore.defaults) {
        defaults.set(mode.rawValue, forKey: modeKey)
    }

    public static func loadCustomColor(from defaults: UserDefaults = WidgetSnapshotStore.defaults) -> WidgetBackground {
        guard let data = defaults.data(forKey: colorKey),
              let color = try? JSONDecoder().decode(WidgetBackground.self, from: data) else { return .defaultCustom }
        return color
    }

    public static func saveCustomColor(_ color: WidgetBackground, to defaults: UserDefaults = WidgetSnapshotStore.defaults) {
        guard let data = try? JSONEncoder().encode(color) else { return }
        defaults.set(data, forKey: colorKey)
    }

    /// Cor base do fundo no modo atual; nil no modo do sistema.
    public static func baseColor(mode: WidgetBackgroundMode, accent: AppAccentColor,
                                 defaults: UserDefaults = WidgetSnapshotStore.defaults) -> WidgetBackground? {
        switch mode {
        case .system: return nil
        case .custom: return loadCustomColor(from: defaults)
        case .accent:
            #if canImport(UIKit)
            return WidgetBackground(color: accent.color)
            #else
            return nil
            #endif
        }
    }
}
