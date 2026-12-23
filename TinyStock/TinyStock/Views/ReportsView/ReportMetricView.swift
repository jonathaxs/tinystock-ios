// ⌘
//  TinyStock/Views/ReportsView/ReportMetricView.swift
//
//  Propósito: Exibir uma métrica financeira ou de volume no resumo dos relatórios.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-08-15.
// ⌘

import SwiftUI

struct ReportMetricView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let title: String
    let value: String
    let symbolName: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if dynamicTypeSize.isAccessibilitySize {
                GlassIcon(systemName: symbolName, color: tint)

                metricTitle
            } else {
                HStack(alignment: .top) {
                    metricTitle

                    Spacer(minLength: 8)

                    GlassIcon(systemName: symbolName, color: tint)
                }
                // Com títulos de uma e de duas linhas lado a lado, os valores ficam na mesma altura.
                .frame(maxHeight: .infinity, alignment: .top)
            }

            Text(value)
                .font(.title2.bold())
                .monospacedDigit()
                // Valor longo diminui um pouco em vez de separar o "R$" do número em duas linhas.
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                .minimumScaleFactor(dynamicTypeSize.isAccessibilitySize ? 1 : 0.7)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        // A altura máxima faz os cartões da mesma linha ficarem do mesmo tamanho.
        .frame(maxWidth: .infinity, minHeight: 104, maxHeight: .infinity, alignment: .leading)
        .appCard()
        .accessibilityElement(children: .combine)
    }

    private var metricTitle: some View {
        Text(title)
            .font(.subheadline)
            .foregroundStyle(.secondary)
    }
}

#Preview {
    ReportMetricView(
        title: "Total vendido",
        value: "R$ 1.240,00",
        symbolName: "banknote.fill",
        tint: .green
    )
    .padding()
}
