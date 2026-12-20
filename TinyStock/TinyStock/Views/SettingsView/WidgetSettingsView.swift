// ⌘
//  TinyStock/Views/SettingsView/WidgetSettingsView.swift
//
//  Propósito: Página Widgets: fundo dos widgets (padrão do sistema, cor de destaque ou cor personalizada)
//             com prévia ao vivo dos tamanhos pequeno e médio, e como adicionar um widget. Formato da página
//             de widgets do Gym Nutshell.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-12-20.
// ⌘

import SwiftUI
import TinyStockCore
import WidgetKit

struct WidgetSettingsView: View {
    @AppStorage(AppAccentColor.storageKey) private var accentRaw = AppAccentColor.defaultColor.rawValue
    // Modo guardado no App Group, onde a extensão dos widgets lê.
    @AppStorage(WidgetBackgroundStore.modeKey, store: WidgetSnapshotStore.defaults)
    private var mode: WidgetBackgroundMode = .system
    @State private var customColor = WidgetBackgroundStore.loadCustomColor().color
    @Environment(\.colorScheme) private var colorScheme

    private var accent: AppAccentColor { AppAccentColor(rawValue: accentRaw) ?? .defaultColor }

    /// A prévia usa os números de verdade da loja, quando o app já gravou o retrato.
    private var snapshot: WidgetSnapshot { WidgetSnapshotStore.load() ?? .placeholder }

    /// Cor base do fundo na prévia; nil no padrão do sistema.
    private var previewBase: WidgetBackground? {
        switch mode {
        case .system: nil
        case .accent: WidgetBackground(color: accent.color)
        case .custom: WidgetBackground(color: customColor)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {

                // Prévia dos dois tamanhos, só visual.
                VStack(alignment: .leading, spacing: 8) {
                    AppSectionLabel(text: String(localized: "settings.color.preview", bundle: .tinyStockCore))
                    HStack(spacing: 12) {
                        previewTile(wide: false)
                        previewTile(wide: true)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .accessibilityHidden(true)
                    .animation(.easeInOut(duration: 0.25), value: mode)
                }

                VStack(alignment: .leading, spacing: 12) {
                    AppSectionLabel(text: String(localized: "widgets.background.header", bundle: .tinyStockCore))
                    ForEach(WidgetBackgroundMode.allCases) { option in
                        optionCard(option)
                    }
                }

                Text(String(localized: "widgets.howTo", bundle: .tinyStockCore))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
            }
            .padding(.horizontal, AppStyle.horizontalPadding)
            .padding(.vertical)
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(String(localized: "widgets.title", bundle: .tinyStockCore))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: mode) { _, newMode in
            // Na primeira vez no modo personalizado, grava a cor para o widget já ter o que desenhar.
            if newMode == .custom { WidgetBackgroundStore.saveCustomColor(WidgetBackground(color: customColor)) }
            WidgetCenter.shared.reloadAllTimelines()
        }
        .onChange(of: customColor) { _, color in
            WidgetBackgroundStore.saveCustomColor(WidgetBackground(color: color))
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    // MARK: - Opções

    private func optionCard(_ option: WidgetBackgroundMode) -> some View {
        let isSelected = mode == option
        return VStack(alignment: .leading, spacing: 10) {
            Button {
                UISelectionFeedbackGenerator().selectionChanged()
                mode = option
            } label: {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(option.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text(option.footer)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer()
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(isSelected ? accent.color : Color.secondary.opacity(0.5))
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityHint(String(localized: "widgets.background.hint", bundle: .tinyStockCore))

            if option == .custom && isSelected {
                ColorPicker(String(localized: "widgets.background.picker", bundle: .tinyStockCore),
                            selection: $customColor, supportsOpacity: false)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .appCard(isSelected: isSelected, accentColor: accent.color)
    }

    // MARK: - Prévia

    /// Mesmo desenho dos widgets: a caixa no pequeno; caixa, loja e status no médio.
    private func previewTile(wide: Bool) -> some View {
        let height: CGFloat = 104
        let primary = previewBase?.contrastingForegroundColor ?? .primary
        let secondary = previewBase.map { $0.contrastingForegroundColor.opacity(0.78) } ?? .secondary
        let summary = snapshot.summary(at: .now)
        return ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(previewBase.map { AnyShapeStyle($0.gradient) } ?? AnyShapeStyle(Color(.secondarySystemGroupedBackground)))
            if wide {
                HStack(spacing: 10) {
                    box(summary, scale: 0.34, label: primary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(snapshot.storeName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(primary)
                            .lineLimit(1)
                        Text(summary.statusText)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(secondary)
                            .lineLimit(2)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10)
            } else {
                VStack(spacing: 0) {
                    Text(snapshot.storeName)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(primary)
                        .lineLimit(1)
                    box(summary, scale: 0.33, label: primary)
                }
                .padding(8)
            }
        }
        .frame(width: wide ? height * 2.1 : height, height: height)
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.primary.opacity(0.08), lineWidth: 0.5))
    }

    private func box(_ summary: HomeSummary, scale: CGFloat, label: Color) -> some View {
        StockBoxView(
            leftValue: summary.products,
            leftLabel: String(localized: "home.box.products", bundle: .tinyStockCore),
            rightValue: summary.units,
            rightLabel: String(localized: "home.box.units", bundle: .tinyStockCore),
            bars: [
                StockBoxBar(value: summary.production, palette: StockBoxView.tealPalette),
                StockBoxBar(value: summary.readyToShip, palette: StockBoxView.graphitePalette(for: colorScheme)),
                StockBoxBar(value: summary.shipped, palette: StockBoxView.deepTealPalette),
            ],
            barLabelColor: label
        )
        .scaleEffect(scale, anchor: .topLeading)
        .frame(width: StockBoxView.size.width * scale, height: StockBoxView.size.height * scale, alignment: .topLeading)
    }
}
