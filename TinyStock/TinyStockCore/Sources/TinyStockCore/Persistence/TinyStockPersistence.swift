// Proposito: Centralizar o schema, o arquivo local e o container privado do CloudKit.
// Created by Jonathas Motta (@jonathaxs) on 2026-09-09.

import Foundation
import SwiftData

public enum TinyStockPersistence {
    public static let cloudContainerIdentifier = "iCloud.com.jonathaxs.TinyStock"
    public static let storeFilename = "TinyStock-v2.store"

    /// Todos os modelos guardados no banco e no iCloud.
    public static let modelTypes: [any PersistentModel.Type] = [
        StoreProfile.self,
        Product.self,
        ProductVariant.self,
        StockMovement.self,
        SalesOrder.self,
        SalesOrderItem.self,
        Sale.self,
        SaleItem.self
    ]

    public static var schema: Schema {
        Schema(modelTypes)
    }

    public static var defaultStoreURL: URL {
        URL.applicationSupportDirectory.appending(path: storeFilename)
    }

    /// Usa a base privada da Conta Apple. O arquivo SQLite continua no mesmo caminho
    /// usado antes da sincronizacao, permitindo que os dados locais sejam exportados.
    public static func cloudConfiguration(
        schema: Schema,
        url: URL = defaultStoreURL
    ) -> ModelConfiguration {
        ModelConfiguration(
            schema: schema,
            url: url,
            cloudKitDatabase: .private(cloudContainerIdentifier)
        )
    }
}

#if DEBUG
import CoreData

extension TinyStockPersistence {
    /// Argumento de inicializacao que pede a criacao do schema (Xcode: Edit Scheme > Run > Arguments).
    public static let initializeSchemaArgument = "-initCloudKitSchema"

    /// So em Debug. O CloudKit so cria um campo quando algum registro chega com valor nele; campos opcionais
    /// que ainda estao vazios em todos os registros (ex: data de cancelamento) ficariam fora do schema e o
    /// app publicado nao conseguiria grava-los. `initializeCloudKitSchema()` cria registros de teste com
    /// todos os campos no ambiente de desenvolvimento e os apaga em seguida. Depois disso o schema e
    /// publicado em producao pelo painel do CloudKit. Precisa rodar antes de abrir o container do SwiftData.
    public static func initializeCloudKitSchemaIfRequested(
        arguments: [String] = ProcessInfo.processInfo.arguments
    ) {
        guard arguments.contains(initializeSchemaArgument) else { return }
        do {
            try autoreleasepool {
                try FileManager.default.createDirectory(
                    at: defaultStoreURL.deletingLastPathComponent(),
                    withIntermediateDirectories: true
                )
                let description = NSPersistentStoreDescription(url: defaultStoreURL)
                description.cloudKitContainerOptions = NSPersistentCloudKitContainerOptions(
                    containerIdentifier: cloudContainerIdentifier
                )
                // Carrega o banco na hora, para o schema ser criado so depois.
                description.shouldAddStoreAsynchronously = false
                guard let model = NSManagedObjectModel.makeManagedObjectModel(for: modelTypes) else {
                    print("CloudKit: nao foi possivel montar o modelo para o schema.")
                    return
                }
                let container = NSPersistentCloudKitContainer(name: "TinyStock", managedObjectModel: model)
                container.persistentStoreDescriptions = [description]
                var loadError: Error?
                container.loadPersistentStores { _, error in loadError = error }
                if let loadError { throw loadError }
                try container.initializeCloudKitSchema()
                // Solta o banco para o SwiftData abrir em seguida.
                for store in container.persistentStoreCoordinator.persistentStores {
                    try container.persistentStoreCoordinator.remove(store)
                }
            }
            print("CloudKit: schema de desenvolvimento criado com todos os campos.")
        } catch {
            print("CloudKit: falha ao criar o schema: \(error)")
        }
    }
}
#endif

