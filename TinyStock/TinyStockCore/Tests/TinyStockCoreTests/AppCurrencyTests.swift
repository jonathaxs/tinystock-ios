// ⌘
//  TinyStockCoreTests/AppCurrencyTests.swift
//
//  Propósito: Testes da moeda do app: região do aparelho, escolha nos Ajustes e casas decimais.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-12-23.
// ⌘

import Foundation
import Observation
import Testing
@testable import TinyStockCore

struct AppCurrencyTests {

    private let brazil = Locale(identifier: "pt_BR")
    private let unitedStates = Locale(identifier: "en_US")
    private let japan = Locale(identifier: "ja_JP")

    @Test func automaticoUsaAMoedaDaRegiao() {
        #expect(AppCurrency.resolvedCode(selected: nil, locale: brazil) == "BRL")
        #expect(AppCurrency.resolvedCode(selected: nil, locale: unitedStates) == "USD")
        #expect(AppCurrency.resolvedCode(selected: nil, locale: Locale(identifier: "de_DE")) == "EUR")
    }

    @Test func regiaoVenceOIdioma() {
        #expect(AppCurrency.regionCode(locale: Locale(identifier: "en_BR")) == "BRL")
    }

    @Test func semRegiaoUsaOPadrao() {
        #expect(AppCurrency.regionCode(locale: Locale(identifier: "")) == AppCurrency.fallbackCode)
    }

    @Test func moedaEscolhidaVenceARegiao() {
        #expect(AppCurrency.resolvedCode(selected: "EUR", locale: brazil) == "EUR")
    }

    @Test func escolhaInvalidaVoltaParaARegiao() {
        #expect(AppCurrency.resolvedCode(selected: "", locale: brazil) == "BRL")
        #expect(AppCurrency.resolvedCode(selected: "XYZ1", locale: brazil) == "BRL")
    }

    @Test func listaIncluiAMoedaDaRegiaoSemRepetir() {
        let iceland = Locale(identifier: "is_IS")
        #expect(AppCurrency.options(locale: iceland).contains("ISK"))
        #expect(Set(AppCurrency.options(locale: brazil)).count == AppCurrency.offeredCodes.count)
        #expect(AppCurrency.sortedOptions(locale: brazil).count == AppCurrency.offeredCodes.count)
    }

    @Test func todaMoedaOferecidaTemNome() {
        for code in AppCurrency.offeredCodes {
            #expect(AppCurrency.localizedName(for: code, locale: brazil) != code)
        }
        #expect(AppCurrency.localizedName(for: "BRL", locale: brazil) == "Real brasileiro")
    }

    @Test func formatadorSegueARegiaoEOCodigo() {
        #expect(CurrencyFormatter.string(from: 18, locale: unitedStates) == "$18.00")
        #expect(CurrencyFormatter.string(from: 18, code: "EUR", locale: unitedStates) == "€18.00")
    }

    @Test func moedaSemCentavosNaoMostraCasasDecimais() {
        #expect(CurrencyFormatter.editableText(from: 1200, locale: japan) == "1200")
        #expect(CurrencyFormatter.editableText(from: Decimal(105) / 10, locale: japan) == "10.5")
        #expect(!CurrencyFormatter.string(from: 1200, locale: japan).contains("."))
    }

    @Test func trocarAMoedaAvisaAsTelas() throws {
        let suite = "AppCurrencyTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let preference = CurrencyPreference(defaults: defaults)
        #expect(preference.selectedCode == nil)

        let didNotify = Flag()
        withObservationTracking { _ = preference.selectedCode } onChange: { didNotify.raise() }
        preference.selectedCode = "USD"

        #expect(didNotify.isRaised)
        #expect(defaults.string(forKey: CurrencyPreference.storageKey) == "USD")

        preference.selectedCode = nil
        #expect(preference.selectedCode == nil)
    }

    /// O `onChange` da observação exige um tipo que possa cruzar threads.
    private final class Flag: @unchecked Sendable {
        private(set) var isRaised = false
        func raise() { isRaised = true }
    }
}
