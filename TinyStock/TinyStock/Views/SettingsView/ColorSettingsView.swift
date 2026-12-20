// ⌘
//  TinyStock/Views/SettingsView/ColorSettingsView.swift
//
//  Propósito: Página Aparência: modo do app (dispositivo, claro ou escuro) e cor de destaque com prévia,
//             no mesmo formato da página do Gym Nutshell.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-09-19.
// ⌘

import SwiftUI
import TinyStockCore

struct ColorSettingsView: View {
    @AppStorage(AppAccentColor.storageKey) private var selectedRawValue = AppAccentColor.defaultColor.rawValue
    @AppStorage(AppearanceMode.storageKey) private var appearanceMode: AppearanceMode = .defaultMode

    /// As cores em linhas de 4.
    private var rows: [[AppAccentColor]] {
        let all = AppAccentColor.allCases
        return stride(from: 0, to: all.count, by: 4).map { Array(all[$0..<min($0 + 4, all.count)]) }
    }

    private var selectedColor: AppAccentColor {
        AppAccentColor(rawValue: selectedRawValue) ?? .defaultColor
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {

                // Modo: segue o dispositivo (padrão), sempre claro ou sempre escuro.
                VStack(alignment: .leading, spacing: 8) {
                    AppSectionLabel(text: String(localized: "settings.appearance.mode.header", bundle: .tinyStockCore))
                    modePicker
                        .padding(12)
                        .appCard()
                }

                // Cores de destaque com a prévia no mesmo cartão, logo abaixo da grade.
                VStack(alignment: .leading, spacing: 8) {
                    AppSectionLabel(text: String(localized: "settings.color.subtitle", bundle: .tinyStockCore))
                    VStack(alignment: .leading, spacing: 0) {
                        colorGrid
                            .padding(.vertical, 18)
                            .padding(.horizontal, 8)

                        Divider()
                            .padding(.horizontal, 18)

                        // Prévia ao vivo: muda assim que uma cor é tocada.
                        VStack(alignment: .leading, spacing: 14) {
                            Text(String(localized: "settings.color.preview", bundle: .tinyStockCore))
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.secondary)
                            ColorPreviewCard(color: selectedColor.color)
                                .animation(.easeInOut(duration: 0.25), value: selectedRawValue)
                        }
                        .padding(18)
                        // Prévia só visual, fora do VoiceOver.
                        .accessibilityHidden(true)
                    }
                    .appCard()
                }
            }
            .padding(.horizontal, AppStyle.horizontalPadding)
            .padding(.vertical)
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(String(localized: "settings.appearance.title", bundle: .tinyStockCore))
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Modo

    private var modePicker: some View {
        HStack(spacing: 10) {
            ForEach(AppearanceMode.allCases) { mode in
                modeButton(mode)
            }
        }
    }

    private func modeButton(_ mode: AppearanceMode) -> some View {
        let isSelected = appearanceMode == mode
        let accent = selectedColor.color
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)

        return Button {
            UISelectionFeedbackGenerator().selectionChanged()
            appearanceMode = mode
        } label: {
            VStack(spacing: 8) {
                Image(systemName: mode.systemImage)
                    .font(.title2)
                    .foregroundStyle(isSelected ? accent : .secondary)
                    .frame(height: 30)
                    .accessibilityHidden(true)
                Text(mode.title)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(isSelected ? accent.opacity(0.12) : Color(.tertiarySystemGroupedBackground), in: shape)
            .overlay(shape.strokeBorder(isSelected ? accent : .clear, lineWidth: 2))
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(mode.title)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
        .accessibilityHint(String(localized: "settings.appearance.mode.hint", bundle: .tinyStockCore))
    }

    // MARK: - Cores

    private var colorGrid: some View {
        // Grid comum (não lazy), como antes: dentro de listas do iOS 18 a LazyVGrid já travou a tela.
        Grid(horizontalSpacing: 8, verticalSpacing: 20) {
            ForEach(rows, id: \.first) { row in
                GridRow {
                    ForEach(row, id: \.self) { color in
                        colorButton(color)
                    }
                }
            }
        }
    }

    private func colorButton(_ color: AppAccentColor) -> some View {
        let isSelected = selectedColor == color

        return Button {
            UISelectionFeedbackGenerator().selectionChanged()
            selectedRawValue = color.rawValue
        } label: {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(color.color)
                        .frame(width: 52, height: 52)

                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.body.weight(.bold))
                            .foregroundStyle(color.checkmarkColor)
                    }
                }
                .overlay {
                    Circle()
                        .stroke(isSelected ? color.color : .clear, lineWidth: 2.5)
                        .padding(-4)
                }

                Text(color.localizedName)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(color.localizedName)
        .accessibilityValue(String(
            localized: isSelected ? "accessibility.selected" : "accessibility.notSelected",
            bundle: .tinyStockCore
        ))
        .accessibilityHint(String(localized: "settings.color.hint", bundle: .tinyStockCore))
    }
}

// MARK: - Prévia

/// Mini versão da Início só com o que recebe a cor escolhida: os botões redondos, o botão Adicionar e um
/// produto selecionado do catálogo. A caixa fica de fora porque as cores dela são fixas (as do ícone).
private struct ColorPreviewCard: View {

    let color: Color

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 10) {
                ForEach(["square.grid.2x2", "chart.bar", "calendar", "gearshape"], id: \.self) { symbol in
                    Image(systemName: symbol)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(color)
                        .frame(width: 44, height: 44)
                        .appGlass(in: Circle())
                }
            }
            .frame(maxWidth: .infinity)

            HStack(spacing: 6) {
                Image(systemName: "plus")
                Text(String(localized: "home.add", bundle: .tinyStockCore))
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 18)
            .frame(height: 40)
            .appGlass(in: Capsule())

            HStack(spacing: 12) {
                Image(systemName: "shippingbox.fill")
                    .font(.title3)
                    .foregroundStyle(color)
                    .frame(width: 40, height: 40)
                    .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "settings.color.preview.product", bundle: .tinyStockCore))
                        .font(.subheadline.weight(.semibold))
                    Text(verbatim: "12")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(color)
                }
                Spacer()
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(color)
            }
            .padding(12)
            .appCard(isSelected: true, accentColor: color)
        }
    }
}

extension AppAccentColor {
    var color: Color {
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

    fileprivate var checkmarkColor: Color {
        self == .yellow || self == .cyan ? .black : .white
    }
}
