// ⌘
//  TinyStockWidget/OrdersWidget.swift
//
//  Propósito: Widget Pedidos: os próximos prazos de produção e despacho da loja, com os atrasados primeiro.
//             Médio (3 pedidos) e grande (7 pedidos). Tocar abre o Calendário.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-12-20.
// ⌘

import SwiftUI
import TinyStockCore
import WidgetKit

struct OrdersWidget: Widget {
    let kind = "OrdersWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: StockProvider()) { entry in
            OrdersWidgetView(entry: entry)
                .widgetURL(WidgetLink.calendar)
                .containerBackground(for: .widget) {
                    WidgetPalette(accent: entry.snapshot.accentColor).background
                }
        }
        .configurationDisplayName(String(localized: "widgets.orders.name", bundle: .tinyStockCore))
        .description(String(localized: "widgets.orders.description", bundle: .tinyStockCore))
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

struct OrdersWidgetView: View {
    let entry: StockEntry
    @Environment(\.widgetFamily) private var family

    private var palette: WidgetPalette { WidgetPalette(accent: entry.snapshot.accentColor) }
    private var limit: Int { family == .systemLarge ? 7 : 3 }
    private var orders: [WidgetOrder] { entry.snapshot.orders }

    var body: some View {
        VStack(alignment: .leading, spacing: family == .systemLarge ? 10 : 6) {
            header
            if orders.isEmpty {
                Spacer(minLength: 0)
                Label(String(localized: "widgets.orders.empty", bundle: .tinyStockCore), systemImage: "checkmark.circle")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondary)
                    .frame(maxWidth: .infinity)
                Spacer(minLength: 0)
            } else {
                ForEach(orders.prefix(limit)) { order in
                    row(order)
                }
                Spacer(minLength: 0)
                if orders.count > limit {
                    Text(String(format: String(localized: "widgets.orders.more", bundle: .tinyStockCore), orders.count - limit))
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(palette.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "calendar")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.accent(entry.snapshot.accentColor))
            Text(String(localized: "widgets.orders.name", bundle: .tinyStockCore))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.primary)
            Spacer(minLength: 4)
            Text(entry.snapshot.storeName)
                .font(.caption)
                .foregroundStyle(palette.secondary)
                .lineLimit(1)
        }
        .accessibilityElement(children: .combine)
    }

    private func row(_ order: WidgetOrder) -> some View {
        let overdue = order.isOverdue(at: entry.date)
        return HStack(spacing: 8) {
            Image(systemName: order.stage == .production ? "hammer.fill" : "shippingbox.fill")
                .font(.caption)
                .foregroundStyle(palette.accent(entry.snapshot.accentColor))
                .frame(width: 18)
            VStack(alignment: .leading, spacing: 0) {
                Text(order.title)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(palette.primary)
                    .lineLimit(1)
                Text(order.deadlineText)
                    .font(.caption2)
                    .foregroundStyle(palette.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            if overdue {
                Text(String(localized: "order.calendar.overdueBadge", bundle: .tinyStockCore))
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(palette.overdue)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview(as: .systemMedium) {
    OrdersWidget()
} timeline: {
    StockEntry(date: .now, snapshot: .placeholder)
}

#Preview(as: .systemLarge) {
    OrdersWidget()
} timeline: {
    StockEntry(date: .now, snapshot: .placeholder)
}
