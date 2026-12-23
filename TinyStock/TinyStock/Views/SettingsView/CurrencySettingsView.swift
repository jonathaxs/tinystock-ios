// ⌘
//  TinyStock/Views/SettingsView/CurrencySettingsView.swift
//
//  Propósito: Página Moeda: automática (região do aparelho) ou uma moeda escolhida para mostrar os preços.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-12-23.
// ⌘

import SwiftUI
import TinyStockCore

struct CurrencySettingsView: View {

    /// Ordenar pelos nomes traduzidos tem custo, então a lista é montada uma vez ao abrir a página.
    @State private var codes = AppCurrency.sortedOptions()

    private var selectedCode: String? { CurrencyPreference.shared.selectedCode }

    var body: some View {
        List {
            Section {
                row(
                    title: String(localized: "settings.currency.automatic", bundle: .tinyStockCore),
                    detail: AppCurrency.localizedName(for: AppCurrency.regionCode()),
                    isSelected: selectedCode == nil
                ) {
                    CurrencyPreference.shared.selectedCode = nil
                }
            } footer: {
                Text(String(localized: "settings.currency.automatic.footer", bundle: .tinyStockCore))
            }

            Section {
                ForEach(codes, id: \.self) { code in
                    row(
                        title: AppCurrency.localizedName(for: code),
                        detail: code,
                        isSelected: selectedCode == code
                    ) {
                        CurrencyPreference.shared.selectedCode = code
                    }
                }
            } header: {
                Text(String(localized: "settings.currency.choose", bundle: .tinyStockCore))
            } footer: {
                Text(String(localized: "settings.currency.choose.footer", bundle: .tinyStockCore))
            }
        }
        .navigationTitle(String(localized: "settings.currency.title", bundle: .tinyStockCore))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(
        title: String,
        detail: String,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            UISelectionFeedbackGenerator().selectionChanged()
            action()
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .foregroundStyle(.primary)
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.tint)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityHint(String(localized: "settings.currency.hint", bundle: .tinyStockCore))
    }
}

#Preview {
    NavigationStack { CurrencySettingsView() }
}
