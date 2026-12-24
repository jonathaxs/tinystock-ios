// ⌘
//  TinyStock/Views/Shared/WidgetSnapshotPublisher.swift
//
//  Propósito: Mantém os widgets em dia: grava o retrato da loja no App Group e pede para o sistema recarregar
//             os widgets ao abrir o app, ao salvar dados, ao trocar de loja ou de cor e ao ir para o fundo.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-12-20.
// ⌘

import SwiftData
import SwiftUI
import TinyStockCore
import WidgetKit

struct WidgetSnapshotPublisher: ViewModifier {
    @Environment(StoreSession.self) private var storeSession
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(AppAccentColor.storageKey) private var accentRaw = AppAccentColor.defaultColor.rawValue
    /// Gravação adiada: várias edições seguidas viram uma gravação só.
    @State private var pending: Task<Void, Never>?

    func body(content: Content) -> some View {
        content
            .onAppear { publish() }
            .onChange(of: storeSession.selectedStoreID) { schedule() }
            .onChange(of: accentRaw) { schedule() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .background { publish() } else if phase == .active { schedule() }
            }
            .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave)) { _ in schedule() }
    }

    private func schedule() {
        pending?.cancel()
        pending = Task {
            try? await Task.sleep(for: .milliseconds(600))
            guard !Task.isCancelled else { return }
            publish()
        }
    }

    private func publish() {
        // Só lê o banco; um erro aqui deixa o widget com o retrato anterior, sem atrapalhar o app.
        _ = try? WidgetSnapshotStore.publish(storeID: storeSession.selectedStoreID, accentColorRaw: accentRaw, in: modelContext)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
