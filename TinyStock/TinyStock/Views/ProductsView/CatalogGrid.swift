// ⌘
//  TinyStock/Views/ProductsView/CatalogGrid.swift
//
//  Propósito: Catálogo em grade: fotos dos produtos (ou das variações) lado a lado. Tocar num produto
//             abre um balão com as ações dele; tocar numa variação abre a edição dela.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-11-09.
// ⌘

import SwiftUI
import TinyStockCore

/// Forma de mostrar o catálogo na Início, lembrada entre aberturas.
enum CatalogViewMode: String, CaseIterable {
    case list, grid

    static let storageKey = "products.catalogViewMode"

    /// Ícone do botão que troca o modo: mostra para onde vai (em lista, o de grade).
    var switchSymbolName: String { self == .list ? "square.grid.2x2" : "list.bullet" }

    var switchAccessibilityLabel: String {
        self == .list
            ? String(localized: "products.viewMode.showGrid", bundle: .tinyStockCore)
            : String(localized: "products.viewMode.showList", bundle: .tinyStockCore)
    }

    var next: CatalogViewMode { self == .list ? .grid : .list }
}

// MARK: - Transformacao lista <-> grade

extension EnvironmentValues {
    /// Espaco da troca lista/grade dos produtos; fora do catalogo da Inicio fica nil e nada se transforma.
    @Entry var catalogMorphNamespace: Namespace.ID? = nil
}

/// Liga a peca a equivalente do outro modo (foto com foto, nome com nome), para ela se transformar na troca.
struct CatalogMorph: ViewModifier {
    @Environment(\.catalogMorphNamespace) private var namespace
    let id: String?
    var properties: MatchedGeometryProperties = .frame

    func body(content: Content) -> some View {
        if let id, let namespace {
            content.matchedGeometryEffect(id: id, in: namespace, properties: properties)
        } else {
            content
        }
    }
}

/// Foto do produto que acompanha o tamanho recebido, para crescer e encolher na troca lista/grade.
/// Com [side] fica fixa (lista); sem ele ocupa o espaco todo (grade).
struct CatalogMorphImage: View {
    let imageData: Data?
    let morphID: UUID?
    var side: CGFloat?

    var body: some View {
        GeometryReader { proxy in
            ProductImageView(imageData: imageData, side: min(proxy.size.width, proxy.size.height))
        }
        .modifier(CatalogMorph(id: morphID.map { "image-\($0)" }))
        .frame(width: side, height: side)
        .accessibilityHidden(true)
    }
}

/// Colunas da grade: quantas couberem com no mínimo 100 pt cada.
private let catalogGridColumns = [GridItem(.adaptive(minimum: 100), spacing: 12, alignment: .top)]

// MARK: - Produtos

struct ProductCatalogGrid: View {
    let products: [Product]
    let variants: [ProductVariant]
    let onAction: (ProductActionsSheet.Action, Product) -> Void

    /// Produto com o balão aberto (nil = nenhum).
    @State private var openProductID: UUID?

    var body: some View {
        LazyVGrid(columns: catalogGridColumns, spacing: 16) {
            ForEach(products) { product in
                tile(product)
            }
        }
        .padding(.vertical, 4)
    }

    private func tile(_ product: Product) -> some View {
        let quantity = ProductVariantService.displayedQuantity(for: product, among: variants)
        let isOpen = Binding(
            get: { openProductID == product.id },
            set: { if !$0 { openProductID = nil } }
        )
        return Button {
            UISelectionFeedbackGenerator().selectionChanged()
            openProductID = product.id
        } label: {
            CatalogGridTile(imageData: product.displayPhoto, title: product.name,
                            detail: quantityText(quantity), morphID: product.id)
        }
        .buttonStyle(.plain)
        .adaptivePopover(isPresented: isOpen) {
            ProductActionsPopover(product: product, quantity: quantity) { action in
                openProductID = nil
                // Espera o balão fechar antes de abrir a folha escolhida.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { onAction(action, product) }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(product.name)
        .accessibilityValue(quantityText(quantity))
        .accessibilityHint(String(localized: "products.grid.hint", bundle: .tinyStockCore))
    }
}

// MARK: - Variações

struct VariantCatalogGrid: View {
    let variants: [ProductVariant]
    let onSelect: (ProductVariant) -> Void

    var body: some View {
        LazyVGrid(columns: catalogGridColumns, spacing: 16) {
            ForEach(variants) { variant in
                let title = variant.isDefault
                    ? String(localized: "products.variants.noVariation", bundle: .tinyStockCore)
                    : variant.name
                Button { onSelect(variant) } label: {
                    CatalogGridTile(imageData: variant.displayPhoto, title: title,
                                    detail: quantityText(Decimal(variant.quantity)))
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(title)
                .accessibilityValue(quantityText(Decimal(variant.quantity)))
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Peças

private func quantityText(_ quantity: Decimal) -> String {
    String(format: String(localized: "products.catalog.quantity", bundle: .tinyStockCore), quantity.formatted())
}

/// Foto quadrada em card, nome e estoque embaixo.
private struct CatalogGridTile: View {
    let imageData: Data?
    let title: String
    let detail: String
    /// Produto que se transforma na linha da lista na troca de modo (nil nas variacoes).
    var morphID: UUID?

    var body: some View {
        VStack(spacing: 6) {
            Color.clear
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    CatalogMorphImage(imageData: imageData, morphID: morphID)
                }
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .modifier(CatalogMorph(id: morphID.map { "name-\($0)" }, properties: .position))
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .contentShape(Rectangle())
    }
}

/// Balão com as mesmas ações da folha de ações do produto, no estilo do Adicionar.
private struct ProductActionsPopover: View {
    let product: Product
    let quantity: Decimal
    let onPick: (ProductActionsSheet.Action) -> Void

    @AppStorage(AppAccentColor.storageKey) private var accentColorRaw = AppAccentColor.defaultColor.rawValue

    private var accentColor: Color {
        (AppAccentColor(rawValue: accentColorRaw) ?? .defaultColor).color
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Text(product.name)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 48)
                Text(quantityText(quantity) + " · " + product.salePrice.currencyText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 10)
                VStack(spacing: 0) {
                    row(.sale, "sale.new.title", "cart.badge.plus")
                    Divider().padding(.leading, 52)
                    row(.stockEntry, "stock.entry.new", "shippingbox.and.arrow.backward")
                    Divider().padding(.leading, 52)
                    row(.newVariant, "stock.entry.newVariant", "plus.square.on.square")
                    Divider().padding(.leading, 52)
                    row(.editVariant, "product.variant.edit.title", "square.and.pencil")
                    Divider().padding(.leading, 52)
                    row(.edit, "product.form.title.edit", "pencil")
                    Divider().padding(.leading, 52)
                    row(.details, "products.details", "info.circle")
                    Divider().padding(.leading, 52)
                    row(.delete, "product.delete", "trash", isDestructive: true)
                }
                .background(Color(.secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(width: 300)
        .frame(maxHeight: 520)
        .fixedSize(horizontal: false, vertical: true)
        .background(Color(.systemGroupedBackground))
    }

    private func row(_ action: ProductActionsSheet.Action, _ titleKey: String, _ systemImage: String,
                     isDestructive: Bool = false) -> some View {
        Button(role: isDestructive ? .destructive : nil) { onPick(action) } label: {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.title3)
                    .foregroundStyle(isDestructive ? .red : accentColor)
                    .frame(width: 28)
                    .accessibilityHidden(true)
                Text(String(localized: String.LocalizationValue(titleKey), bundle: .tinyStockCore))
                    .foregroundStyle(isDestructive ? .red : Color.primary)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
