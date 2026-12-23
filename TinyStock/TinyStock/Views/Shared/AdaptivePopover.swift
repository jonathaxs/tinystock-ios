// ⌘
//  TinyStock/Views/Shared/AdaptivePopover.swift
//
//  Propósito: Balão preso a uma view que abre para baixo e só abre para cima quando falta espaço
//             embaixo. Se não couber em nenhum lado, avança por cima da própria view em vez de sair
//             cortado. No iPhone continua balão, sem virar sheet.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-11-07.
// ⌘

import SwiftUI
import UIKit

extension View {

    /// Balão preso à view: abre para baixo (seta no topo) e, quando falta espaço embaixo e sobra em
    /// cima (ex.: última linha de uma lista rolada até o fim), abre para cima.
    ///
    /// `neededHeight` é a altura do conteúdo. Com ela, um balão que não cabe nem embaixo nem em cima
    /// (ex.: caixa da Início no iPhone Duo) encosta a seta mais para dentro da view, só o que faltar.
    func adaptivePopover<Content: View>(isPresented: Binding<Bool>,
                                        neededHeight: CGFloat? = nil,
                                        @ViewBuilder content: @escaping () -> Content) -> some View {
        modifier(AdaptivePopoverModifier(isPresented: isPresented, neededHeight: neededHeight,
                                         popoverContent: content))
    }
}

/// Espaço mínimo embaixo para o balão abrir para baixo sem ficar espremido.
private let popoverComfortableHeight: CGFloat = 360

/// Altura da seta do balão, com uma folga pequena.
private let popoverArrowHeight: CGFloat = 16

/// Distância mínima que o sistema deixa entre o balão e a borda da tela.
private let popoverScreenMargin: CGFloat = 20

/// Lado em que o balão abre e o ponto da view (0 = topo, 1 = base) onde a seta encosta.
private struct PopoverPlacement: Equatable {
    var opensUp = false
    var anchorY: CGFloat = 1
}

/// Abre para cima só quando embaixo tem pouco espaço e em cima tem mais.
private func popoverPlacement(frame: CGRect, in window: UIWindow, neededHeight: CGFloat?) -> PopoverPlacement {
    let insets = window.safeAreaInsets
    let below = window.bounds.height - max(insets.bottom, popoverScreenMargin) - frame.maxY
    let above = frame.minY - max(insets.top, popoverScreenMargin)
    let needed = neededHeight.map { $0 + popoverArrowHeight }
    let opensUp = below < (needed ?? popoverComfortableHeight) && above > below

    // O que faltar de altura vira avanço da seta para dentro da view.
    var overlap: CGFloat = 0
    if let needed, frame.height > 0 {
        let missing = needed - (opensUp ? above : below)
        // Arredondado para a rolagem não redesenhar a cada fração de ponto.
        overlap = (min(max(missing / frame.height, 0), 1) * 100).rounded() / 100
    }
    return PopoverPlacement(opensUp: opensUp, anchorY: opensUp ? overlap : 1 - overlap)
}

private struct AdaptivePopoverModifier<PopoverContent: View>: ViewModifier {

    @Binding var isPresented: Bool
    let neededHeight: CGFloat?
    let popoverContent: () -> PopoverContent

    @State private var placement = PopoverPlacement()

    func body(content: Content) -> some View {
        content
            // Acompanha a posição na tela (rolagem incluída) e decide o lado antes de abrir.
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                guard let window = UIApplication.shared.connectedScenes
                    .compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first else { return }
                let newPlacement = popoverPlacement(frame: frame, in: window, neededHeight: neededHeight)
                if newPlacement != placement { placement = newPlacement }
            }
            .popover(isPresented: $isPresented,
                     attachmentAnchor: .point(UnitPoint(x: 0.5, y: placement.anchorY)),
                     arrowEdge: placement.opensUp ? .bottom : .top) {
                popoverContent()
                    .presentationCompactAdaptation(.popover)
            }
    }
}
