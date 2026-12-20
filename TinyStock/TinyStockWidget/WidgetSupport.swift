// ⌘
//  TinyStockWidget/WidgetSupport.swift
//
//  Propósito: Peças comuns aos widgets: a linha do tempo (lê o retrato do App Group), o fundo escolhido em
//             Ajustes > Widgets e as cores de texto que contrastam com esse fundo.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-12-20.
// ⌘

import SwiftUI
import TinyStockCore
import WidgetKit

// MARK: - Linha do tempo

struct StockEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct StockProvider: TimelineProvider {

    func placeholder(in context: Context) -> StockEntry {
        StockEntry(date: Date(), snapshot: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (StockEntry) -> Void) {
        completion(StockEntry(date: Date(), snapshot: WidgetSnapshotStore.load() ?? .placeholder))
    }

    /// Uma entrada agora e outra à meia-noite, quando os prazos de ontem viram atraso. Mudanças nos dados
    /// chegam antes disso: o app pede para recarregar a cada gravação.
    func getTimeline(in context: Context, completion: @escaping (Timeline<StockEntry>) -> Void) {
        let snapshot = WidgetSnapshotStore.load() ?? .placeholder
        let now = Date()
        let midnight = Calendar.current.nextDate(after: now, matching: DateComponents(hour: 0, minute: 0),
                                                 matchingPolicy: .nextTime) ?? now.addingTimeInterval(3_600)
        let entries = [StockEntry(date: now, snapshot: snapshot), StockEntry(date: midnight, snapshot: snapshot)]
        completion(Timeline(entries: entries, policy: .after(midnight)))
    }
}

// MARK: - Fundo e contraste

/// Fundo e cores de texto do modo escolhido em Ajustes > Widgets.
struct WidgetPalette {
    let base: WidgetBackground?

    init(accent: AppAccentColor) {
        base = WidgetBackgroundStore.baseColor(mode: WidgetBackgroundStore.loadMode(), accent: accent)
    }

    var primary: Color { base?.contrastingForegroundColor ?? .primary }
    var secondary: Color { base.map { $0.contrastingForegroundColor.opacity(0.78) } ?? .secondary }
    /// Destaque do texto: a cor do app no fundo do sistema; no fundo colorido, a cor de contraste.
    func accent(_ color: AppAccentColor) -> Color { base == nil ? color.color : primary }
    /// Vermelho do atraso; no fundo colorido fica com a cor de contraste para não sumir.
    var overdue: Color { base == nil ? .red : primary }

    @ViewBuilder
    var background: some View {
        if let base {
            base.gradient
        } else {
            Rectangle().fill(.fill.tertiary)
        }
    }
}

// MARK: - Caixa

/// A caixa da Início num tamanho que cabe no widget.
struct WidgetBox: View {
    let summary: HomeSummary
    let scale: CGFloat
    let labelColor: Color
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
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
            barLabelColor: labelColor
        )
        .scaleEffect(scale, anchor: .topLeading)
        .frame(width: StockBoxView.size.width * scale, height: StockBoxView.size.height * scale, alignment: .topLeading)
    }
}

/// Endereços que os widgets abrem no app.
enum WidgetLink {
    static let home = URL(string: "tinystock://home")!
    static let calendar = URL(string: "tinystock://calendar")!
}
