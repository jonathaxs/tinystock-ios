// ⌘
//  TinyStockCore/Models/DisplayPhoto.swift
//
//  Propósito: Leitura segura das fotos nas telas, mesmo com o registro recém-apagado.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-12-24.
// ⌘

import Foundation
import SwiftData

/// A foto fica fora do banco (`externalStorage`) e só é carregada quando alguém a lê. Depois de apagar e salvar,
/// o registro perde o contexto e ler `imageData` encerra o app. As telas ainda desenham a linha apagada durante a
/// animação de saída, por isso leem `displayPhoto`, que nesse caso devolve nil e mostra o espaço reservado.
public extension Product {
    var displayPhoto: Data? { modelContext == nil ? nil : imageData }
}

public extension ProductVariant {
    var displayPhoto: Data? { modelContext == nil ? nil : imageData }
}

public extension StoreProfile {
    var displayPhoto: Data? { modelContext == nil ? nil : imageData }
}
