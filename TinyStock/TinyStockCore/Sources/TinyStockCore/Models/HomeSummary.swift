// ⌘
//  TinyStockCore/Models/HomeSummary.swift
//
//  Propósito: Números da loja que a caixa da Início e os widgets mostram: produtos, unidades em estoque,
//             pedidos em aberto por etapa e atrasos, mais a frase curta de status.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-11-07.
// ⌘

import Foundation

public struct HomeSummary: Equatable, Codable, Sendable {
    public var products = 0
    public var units = 0
    public var outOfStock = 0
    public var production = 0
    public var readyToShip = 0
    public var shipped = 0
    public var overdue = 0

    public var openOrders: Int { production + readyToShip + shipped }

    public init() {}

    public init(products: [Product], variants: [ProductVariant], orders: [SalesOrder], now: Date, calendar: Calendar) {
        self.products = products.count
        for product in products {
            let quantity = variants.filter { $0.belongs(to: product) }.reduce(0) { $0 + $1.quantity }
            units += quantity
            if quantity <= 0 { outOfStock += 1 }
        }
        for order in orders {
            guard let status = order.status else { continue }
            switch status {
            case .new:
                // Pedido recém-criado segue para produção ou envio conforme o tipo.
                if order.fulfillment == .production { production += 1 } else { readyToShip += 1 }
            case .awaitingProduction, .inProduction: production += 1
            case .readyToShip: readyToShip += 1
            case .shipped: shipped += 1
            case .completed, .cancelled: break
            }
            if SalesOrderSchedule.isOverdue(order, now: now, calendar: calendar) { overdue += 1 }
        }
    }

    /// Uma frase só, do que mais pede atenção para o que menos pede.
    public var statusText: String {
        if products == 0 {
            return String(localized: "home.status.empty", bundle: .tinyStockCore)
        }
        if overdue > 0 {
            return String(format: String(localized: "home.status.overdue", bundle: .tinyStockCore), overdue)
        }
        if outOfStock > 0 {
            return String(format: String(localized: "home.status.outOfStock", bundle: .tinyStockCore), outOfStock)
        }
        if openOrders > 0 {
            return String(format: String(localized: "home.status.open", bundle: .tinyStockCore), openOrders)
        }
        return String(localized: "home.status.allGood", bundle: .tinyStockCore)
    }

    /// Leitura única da caixa para o VoiceOver.
    public var accessibilityText: String {
        String(format: String(localized: "home.box.a11y", bundle: .tinyStockCore),
               products, units, production, readyToShip, shipped)
    }
}
