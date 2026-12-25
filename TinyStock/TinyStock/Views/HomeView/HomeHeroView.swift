// ⌘
//  TinyStock/Views/HomeView/HomeHeroView.swift
//
//  Propósito: Resumo da loja no topo da Início: a caixa do ícone com produtos, unidades em estoque e
//             pedidos em aberto por etapa, mais uma frase curta de status. Tocar na caixa explica os números.
//             Os números (HomeSummary) e a caixa (StockBoxView) ficam no Core, divididos com os widgets.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-11-07.
// ⌘

import SwiftData
import SwiftUI
import TinyStockCore

struct HomeHeroView: View {

    let products: [Product]
    let variants: [ProductVariant]

    @Environment(\.calendar) private var calendar
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query private var orders: [SalesOrder]
    /// Quando as barras crescem: na primeira vez que a caixa aparece e ao sair das boas-vindas. Fora disso ela
    /// ja nasce pronta, porque e recriada ao entrar e sair do Editar.
    private enum Entrance { case launch, afterWelcome, done }
    @MainActor private static var entrance = Entrance.launch
    @State private var growth: CGFloat = HomeHeroView.entrance == .done ? 1 : 0
    @State private var showsInfo = false
    /// Altura do balão da caixa; acompanha o tamanho do texto.
    @ScaledMetric(relativeTo: .body) private var infoHeight: CGFloat = 292
    /// Sobe a cada toque e dispara a quicada da caixa.
    @State private var bounceTrigger = 0

    /// Chamado ao concluir as boas-vindas, antes de a Inicio aparecer.
    @MainActor static func playEntranceAfterWelcome() {
        entrance = .afterWelcome
    }

    init(storeID: UUID, products: [Product], variants: [ProductVariant]) {
        self.products = products
        self.variants = variants
        _orders = Query(filter: #Predicate<SalesOrder> { $0.storeID == storeID })
    }

    var body: some View {
        // Recalcula atrasos quando a tela cruza a meia-noite.
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let summary = HomeSummary(products: products, variants: variants, orders: orders,
                                      now: context.date, calendar: calendar)
            content(summary)
        }
    }

    private func content(_ summary: HomeSummary) -> some View {
        VStack(spacing: 6) {
            Button {
                showsInfo = true
                if !reduceMotion { bounceTrigger += 1 }
            } label: {
                StockBoxView(
                    leftValue: summary.products,
                    leftLabel: String(localized: "home.box.products", bundle: .tinyStockCore),
                    rightValue: summary.units,
                    rightLabel: String(localized: "home.box.units", bundle: .tinyStockCore),
                    bars: bars(for: summary),
                    growth: growth
                )
                // Quicada ao tocar: encolhe um pouco e volta com mola.
                .keyframeAnimator(initialValue: 1.0, trigger: bounceTrigger) { box, scale in
                    box.scaleEffect(scale)
                } keyframes: { _ in
                    CubicKeyframe(0.92, duration: 0.09)
                    SpringKeyframe(1.0, duration: 0.5, spring: .init(response: 0.4, dampingRatio: 0.35))
                }
            }
            .buttonStyle(.plain)
            .adaptivePopover(isPresented: $showsInfo, neededHeight: infoHeight) {
                HomeBoxInfoPopover(summary: summary, graphite: StockBoxView.graphitePalette(for: colorScheme))
            }
            .accessibilityLabel(summary.accessibilityText)
            .accessibilityHint(String(localized: "home.box.hint", bundle: .tinyStockCore))

            Text(summary.statusText)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .onAppear {
            guard growth == 0 else { return }
            // Espera as boas-vindas terminarem de sumir (0,5 s no TinyStockApp), para a subida ser vista.
            // Ali a subida tambem e um pouco mais lenta.
            let isAfterWelcome = Self.entrance == .afterWelcome
            Self.entrance = .done
            if reduceMotion {
                growth = 1
            } else {
                withAnimation(.spring(response: isAfterWelcome ? 0.9 : 0.7, dampingFraction: 0.8)
                    .delay(isAfterWelcome ? 0.6 : 0.15)) { growth = 1 }
            }
        }
    }

    private func bars(for summary: HomeSummary) -> [StockBoxBar] {
        [
            StockBoxBar(value: summary.production, palette: StockBoxView.tealPalette),
            StockBoxBar(value: summary.readyToShip, palette: StockBoxView.graphitePalette(for: colorScheme)),
            StockBoxBar(value: summary.shipped, palette: StockBoxView.deepTealPalette)
        ]
    }
}

// MARK: - Balão explicativo

/// Explica cada número da caixa na mesma disposição dela: os pedidos das barras em cima e o catálogo
/// dos lados embaixo (produtos à esquerda, estoque à direita).
private struct HomeBoxInfoPopover: View {

    let summary: HomeSummary
    let graphite: StockBoxView.BarPalette

    var body: some View {
        // Com texto muito grande o balão pode passar da altura da tela: aí o conteúdo rola.
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
        .frame(width: 320)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "home.box.info.title", bundle: .tinyStockCore))
                .font(.headline)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)

            AppSectionLabel(text: String(localized: "home.box.info.orders", bundle: .tinyStockCore))
            HStack(spacing: 8) {
                tile(StockBoxView.tealPalette.right, "home.box.info.production", summary.production)
                tile(graphite.right, "home.box.info.ready", summary.readyToShip)
                tile(StockBoxView.deepTealPalette.right, "home.box.info.shipped", summary.shipped)
            }

            AppSectionLabel(text: String(localized: "home.box.info.catalog", bundle: .tinyStockCore))
            HStack(spacing: 8) {
                tile(StockBoxView.leftLegend, "home.box.info.products", summary.products)
                tile(StockBoxView.rightLegend, "home.box.info.units", summary.units)
            }
        }
        .padding(16)
    }

    private func tile(_ color: Color, _ titleKey: String, _ value: Int) -> some View {
        VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(color.gradient)
                .frame(width: 22, height: 8)
                .accessibilityHidden(true)
            Text(value, format: .number)
                .font(.title2.weight(.bold))
                .fontDesign(.rounded)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(String(localized: String.LocalizationValue(titleKey), bundle: .tinyStockCore))
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .padding(.horizontal, 4)
        .background(Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
