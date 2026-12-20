// ⌘
//  TinyStockWidget/TinyStockWidgetBundle.swift
//
//  Propósito: Ponto de entrada da extensão: os widgets Estoque (caixa da Início) e Pedidos (próximos prazos).
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-12-20.
// ⌘

import SwiftUI
import WidgetKit

@main
struct TinyStockWidgetBundle: WidgetBundle {
    var body: some Widget {
        StockWidget()
        OrdersWidget()
    }
}
