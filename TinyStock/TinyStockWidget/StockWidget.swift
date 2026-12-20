// ⌘
//  TinyStockWidget/StockWidget.swift
//
//  Propósito: Widget Estoque: a caixa da Início com produtos, unidades e pedidos em aberto, mais a frase de
//             status. Pequeno, médio e na Tela Bloqueada.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-12-20.
// ⌘

import SwiftUI
import TinyStockCore
import WidgetKit

struct StockWidget: Widget {
    let kind = "StockWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: StockProvider()) { entry in
            StockWidgetView(entry: entry)
                .widgetURL(WidgetLink.home)
                .containerBackground(for: .widget) {
                    WidgetPalette(accent: entry.snapshot.accentColor).background
                }
        }
        .configurationDisplayName(String(localized: "widgets.stock.name", bundle: .tinyStockCore))
        .description(String(localized: "widgets.stock.description", bundle: .tinyStockCore))
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

struct StockWidgetView: View {
    let entry: StockEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme

    private var summary: HomeSummary { entry.snapshot.summary(at: entry.date) }
    private var palette: WidgetPalette { WidgetPalette(accent: entry.snapshot.accentColor) }

    var body: some View {
        Group {
            switch family {
            case .systemMedium: medium
            case .accessoryRectangular: lockScreen
            default: small
            }
        }
        // Um elemento só no VoiceOver: a loja, os números da caixa e o status.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([entry.snapshot.storeName, summary.accessibilityText, summary.statusText].joined(separator: ". "))
    }

    // MARK: Pequeno

    private var small: some View {
        VStack(spacing: 2) {
            Text(entry.snapshot.storeName)
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            WidgetBox(summary: summary, scale: 0.52, labelColor: palette.primary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: Médio

    private var medium: some View {
        HStack(spacing: 12) {
            WidgetBox(summary: summary, scale: 0.55, labelColor: palette.primary)
            VStack(alignment: .leading, spacing: 6) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(entry.snapshot.storeName)
                        .font(.headline)
                        .foregroundStyle(palette.primary)
                        .lineLimit(1)
                    Text(summary.statusText)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(summary.overdue > 0 ? palette.overdue : palette.secondary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                }
                legend(StockBoxView.tealPalette.right, "home.box.info.production", summary.production)
                legend(StockBoxView.graphitePalette(for: colorScheme).right, "home.box.info.ready", summary.readyToShip)
                legend(StockBoxView.deepTealPalette.right, "home.box.info.shipped", summary.shipped)
            }
            Spacer(minLength: 0)
        }
    }

    private func legend(_ color: Color, _ key: String, _ value: Int) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(color.gradient)
                .frame(width: 12, height: 6)
            Text(String(localized: String.LocalizationValue(key), bundle: .tinyStockCore))
                .font(.caption2)
                .foregroundStyle(palette.secondary)
                .lineLimit(1)
            Spacer(minLength: 4)
            Text(value, format: .number)
                .font(.caption.weight(.bold))
                .fontDesign(.rounded)
                .monospacedDigit()
                .foregroundStyle(palette.primary)
        }
    }

    // MARK: Tela Bloqueada

    private var lockScreen: some View {
        VStack(alignment: .leading, spacing: 1) {
            Label(entry.snapshot.storeName, systemImage: "shippingbox.fill")
                .font(.headline)
                .lineLimit(1)
                .widgetAccentable()
            Text("\(summary.products) \(String(localized: "home.box.products", bundle: .tinyStockCore)) · \(summary.units) \(String(localized: "home.box.units", bundle: .tinyStockCore))")
                .font(.caption)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(summary.statusText)
                .font(.caption)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview(as: .systemSmall) {
    StockWidget()
} timeline: {
    StockEntry(date: .now, snapshot: .placeholder)
}

#Preview(as: .systemMedium) {
    StockWidget()
} timeline: {
    StockEntry(date: .now, snapshot: .placeholder)
}
