// ⌘
//  TinyStockCore/Widgets/WidgetSnapshot.swift
//
//  Propósito: Retrato pronto da loja selecionada para os widgets: os números da caixa e os pedidos em
//             aberto com prazo. O app escreve (WidgetSnapshotStore) e o widget só lê, sem abrir o banco.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-12-20.
// ⌘

import Foundation

public struct WidgetSnapshot: Codable, Sendable, Equatable {

    public var storeName: String
    public var summary: HomeSummary
    /// Pedidos em aberto com prazo, do prazo mais antigo para o mais novo (os atrasados vêm primeiro).
    public var orders: [WidgetOrder]
    public var accentColorRaw: String
    public var updatedAt: Date

    /// Limite de pedidos guardados: o widget grande mostra poucos, mas a contagem de atrasos usa todos.
    public static let maxOrders = 50

    public init(storeName: String, summary: HomeSummary, orders: [WidgetOrder],
                accentColorRaw: String, updatedAt: Date = Date()) {
        self.storeName = storeName
        self.summary = summary
        self.orders = orders
        self.accentColorRaw = accentColorRaw
        self.updatedAt = updatedAt
    }

    public var accentColor: AppAccentColor {
        AppAccentColor(rawValue: accentColorRaw) ?? .defaultColor
    }

    /// Números da caixa com os atrasos recontados para a hora de agora: o retrato pode ter sido escrito ontem.
    public func summary(at now: Date, calendar: Calendar = .current) -> HomeSummary {
        var result = summary
        result.overdue = orders.filter { $0.isOverdue(at: now, calendar: calendar) }.count
        return result
    }

    /// Retrato montado a partir do banco, só com o que é da loja.
    public init(storeName: String, products: [Product], variants: [ProductVariant], orders: [SalesOrder],
                accentColorRaw: String, now: Date = Date(), calendar: Calendar = .current) {
        let summary = HomeSummary(products: products, variants: variants, orders: orders, now: now, calendar: calendar)
        let open = orders.compactMap(WidgetOrder.init(order:))
            .sorted { $0.earliestDeadline < $1.earliestDeadline }
        self.init(storeName: storeName, summary: summary, orders: Array(open.prefix(Self.maxOrders)),
                  accentColorRaw: accentColorRaw, updatedAt: now)
    }

    /// Exemplo da galeria de widgets e do preview, antes de o app escrever o primeiro retrato.
    public static var placeholder: WidgetSnapshot {
        var summary = HomeSummary()
        summary.products = 12
        summary.units = 86
        summary.production = 3
        summary.readyToShip = 2
        summary.shipped = 4
        let day: TimeInterval = 86_400
        let now = Date()
        let sample = String(localized: "settings.color.preview.product", bundle: .tinyStockCore)
        return WidgetSnapshot(
            storeName: "TinyStock",
            summary: summary,
            orders: [
                WidgetOrder(id: UUID(), title: sample, stage: .production, dueAt: now + day, earliestDeadline: now + day),
                WidgetOrder(id: UUID(), title: sample, stage: .shipping, dueAt: now + 2 * day, earliestDeadline: now + 2 * day),
                WidgetOrder(id: UUID(), title: sample, stage: .shipping, dueAt: now + 4 * day, earliestDeadline: now + 4 * day),
            ],
            accentColorRaw: AppAccentColor.defaultColor.rawValue,
            updatedAt: now
        )
    }
}

/// Um pedido em aberto no widget: o que é, em que etapa está e o próximo prazo.
public struct WidgetOrder: Codable, Sendable, Equatable, Identifiable {

    public enum Stage: String, Codable, Sendable {
        case production, shipping
    }

    public let id: UUID
    public let title: String
    public let stage: Stage
    /// Próximo prazo da etapa atual, o que aparece na linha.
    public let dueAt: Date
    /// Prazo mais antigo ainda pendente; passou de hoje, o pedido está atrasado.
    public let earliestDeadline: Date

    public init(id: UUID, title: String, stage: Stage, dueAt: Date, earliestDeadline: Date) {
        self.id = id
        self.title = title
        self.stage = stage
        self.dueAt = dueAt
        self.earliestDeadline = earliestDeadline
    }

    /// Mesmos prazos da regra de atraso do app (SalesOrderSchedule.isOverdue). Sem prazo, fica de fora.
    public init?(order: SalesOrder) {
        let stage: Stage
        let deadlines: [Date]
        switch order.status {
        case .awaitingProduction, .inProduction:
            stage = .production
            deadlines = [order.productionDueAt, order.shippingDueAt].compactMap { $0 }
        case .readyToShip:
            stage = .shipping
            deadlines = [order.shippingDueAt].compactMap { $0 }
        default:
            return nil
        }
        guard let earliest = deadlines.min(), let next = deadlines.first else { return nil }
        id = order.id
        title = Self.title(for: order)
        self.stage = stage
        dueAt = next
        earliestDeadline = earliest
    }

    public func isOverdue(at now: Date, calendar: Calendar = .current) -> Bool {
        calendar.startOfDay(for: earliestDeadline) < calendar.startOfDay(for: now)
    }

    /// "Produzir até 12 de dez." ou "Despachar até ...", o mesmo texto da fila do Calendário.
    public var deadlineText: String {
        let key = stage == .production ? "order.queue.productionDate" : "order.queue.shippingDate"
        return String(format: String(localized: String.LocalizationValue(key), bundle: .tinyStockCore),
                      dueAt.formatted(.dateTime.day().month(.abbreviated)))
    }

    /// Mesmo título da linha do Calendário: o primeiro produto e quantos itens a mais.
    static func title(for order: SalesOrder) -> String {
        let items = order.itemList
        guard let first = items.first else {
            return String(localized: "order.queue.untitled", bundle: .tinyStockCore)
        }
        guard items.count > 1 else { return first.productName }
        return String(format: String(localized: "order.queue.moreItems", bundle: .tinyStockCore),
                      first.productName, (items.count - 1).formatted())
    }
}
