// Proposito: Conferir o retrato dos widgets: pedidos com prazo, atrasos recontados e gravacao no App Group.
// Created by Jonathas Motta (@jonathaxs) on 2026-12-20.

import Foundation
import SwiftData
import Testing
@testable import TinyStockCore

@Suite(.serialized)
@MainActor
struct WidgetSnapshotTests {
    private let calendar = Calendar(identifier: .gregorian)
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let day: TimeInterval = 86_400

    /// UserDefaults so do teste, para nao mexer no App Group de verdade.
    private func makeDefaults() -> UserDefaults {
        let name = "WidgetSnapshotTests.\(UUID().uuidString)"
        return UserDefaults(suiteName: name)!
    }

    @Test func pedidoSemPrazoOuEncerradoFicaDeFora() {
        #expect(WidgetOrder(order: SalesOrder(fulfillment: .production)) == nil)
        #expect(WidgetOrder(order: SalesOrder(status: .shipped, shippingDueAt: now)) == nil)
        #expect(WidgetOrder(order: SalesOrder(status: .completed, shippingDueAt: now)) == nil)
    }

    @Test func producaoUsaOPrazoMaisAntigoParaAtraso() throws {
        let order = SalesOrder(fulfillment: .production, status: .inProduction,
                               productionDueAt: now + 3 * day, shippingDueAt: now - day)
        let item = try #require(WidgetOrder(order: order))
        #expect(item.stage == .production)
        #expect(item.dueAt == now + 3 * day)
        #expect(item.earliestDeadline == now - day)
        #expect(item.isOverdue(at: now, calendar: calendar))
    }

    @Test func atrasoERecontadoNaHoraDoWidget() {
        let order = WidgetOrder(id: UUID(), title: "Caneca", stage: .shipping, dueAt: now + day, earliestDeadline: now + day)
        let snapshot = WidgetSnapshot(storeName: "Loja", summary: HomeSummary(), orders: [order],
                                      accentColorRaw: AppAccentColor.blue.rawValue, updatedAt: now)
        #expect(snapshot.summary(at: now, calendar: calendar).overdue == 0)
        // Dois dias depois, sem o app abrir, o widget ja mostra o atraso.
        #expect(snapshot.summary(at: now + 2 * day, calendar: calendar).overdue == 1)
    }

    @Test func retratoVaiEVoltaPeloAppGroup() {
        let defaults = makeDefaults()
        let snapshot = WidgetSnapshot.placeholder
        WidgetSnapshotStore.save(snapshot, to: defaults)
        #expect(WidgetSnapshotStore.load(from: defaults) == snapshot)
    }

    @Test func publicarMontaORetratoSoDaLojaSelecionada() throws {
        let context = try TestDatabase.makeCleanContext()
        let store = StoreProfile(name: "Ateliê")
        let other = StoreProfile(name: "Outra")
        context.insert(store)
        context.insert(other)
        let product = Product(storeID: store.id, name: "Caneca")
        context.insert(product)
        context.insert(ProductVariant(storeID: store.id, productID: product.id, name: "Verde", quantity: 5))
        context.insert(Product(storeID: other.id, name: "Nao entra"))
        context.insert(SalesOrder(storeID: store.id, fulfillment: .readyStock, shippingDueAt: now + day))
        context.insert(SalesOrder(storeID: store.id, fulfillment: .production, productionDueAt: now - 2 * day))
        context.insert(SalesOrder(storeID: other.id, fulfillment: .readyStock, shippingDueAt: now))
        try context.save()

        let defaults = makeDefaults()
        let snapshot = try WidgetSnapshotStore.publish(storeID: store.id, accentColorRaw: AppAccentColor.green.rawValue,
                                                       in: context, now: now, to: defaults)
        #expect(snapshot.storeName == "Ateliê")
        #expect(snapshot.summary.products == 1)
        #expect(snapshot.summary.units == 5)
        #expect(snapshot.orders.count == 2)
        // O atrasado vem primeiro.
        #expect(snapshot.orders.first?.stage == .production)
        #expect(snapshot.summary(at: now).overdue == 1)
        #expect(WidgetSnapshotStore.load(from: defaults) == snapshot)
    }

    @Test func fundoPadraoEOSistemaECorPersonalizadaFicaGuardada() {
        let defaults = makeDefaults()
        #expect(WidgetBackgroundStore.loadMode(from: defaults) == .system)
        #expect(WidgetBackgroundStore.loadCustomColor(from: defaults) == .defaultCustom)
        WidgetBackgroundStore.saveMode(.custom, to: defaults)
        WidgetBackgroundStore.saveCustomColor(WidgetBackground(red: 1, green: 1, blue: 0.9), to: defaults)
        #expect(WidgetBackgroundStore.loadMode(from: defaults) == .custom)
        #expect(WidgetBackgroundStore.loadCustomColor(from: defaults).contrastingForegroundColor == .black)
    }

    @Test func modosDeFundoTemTextoTraduzido() {
        for mode in WidgetBackgroundMode.allCases {
            #expect(!mode.title.hasPrefix("widgets."))
            #expect(!mode.footer.hasPrefix("widgets."))
        }
    }
}
