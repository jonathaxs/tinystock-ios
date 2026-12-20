// ⌘
//  TinyStockCore/Widgets/WidgetSnapshotStore.swift
//
//  Propósito: Lê e escreve o WidgetSnapshot no UserDefaults do App Group, a pasta dividida entre o app e
//             a extensão dos widgets. Também monta o retrato direto do banco, para o app só chamar `publish`.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-12-20.
// ⌘

import Foundation
import SwiftData

public enum WidgetSnapshotStore {

    public static let appGroupID = "group.com.jonathaxs.tinystock"
    public static let storageKey = "widget.snapshot.v1"

    /// UserDefaults do App Group. Nos testes (sem App Group) cai no padrão.
    public static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupID) ?? .standard
    }

    public static func save(_ snapshot: WidgetSnapshot, to defaults: UserDefaults = defaults) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: storageKey)
    }

    public static func load(from defaults: UserDefaults = defaults) -> WidgetSnapshot? {
        guard let data = defaults.data(forKey: storageKey) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    /// Monta o retrato da loja a partir do banco e grava. Devolve o retrato para quem quiser conferir.
    @discardableResult
    public static func publish(storeID: UUID, accentColorRaw: String, in context: ModelContext,
                               now: Date = Date(), to defaults: UserDefaults = defaults) throws -> WidgetSnapshot {
        let store = try context.fetch(FetchDescriptor<StoreProfile>(predicate: #Predicate { $0.id == storeID })).first
        let products = try context.fetch(FetchDescriptor<Product>(predicate: #Predicate { $0.storeID == storeID }))
        let variants = try context.fetch(FetchDescriptor<ProductVariant>(predicate: #Predicate { $0.storeID == storeID }))
        let orders = try context.fetch(FetchDescriptor<SalesOrder>(predicate: #Predicate { $0.storeID == storeID }))
        let snapshot = WidgetSnapshot(
            storeName: store?.name ?? StoreProfileService.localizedDefaultName,
            products: products, variants: variants, orders: orders,
            accentColorRaw: accentColorRaw, now: now
        )
        save(snapshot, to: defaults)
        return snapshot
    }
}
