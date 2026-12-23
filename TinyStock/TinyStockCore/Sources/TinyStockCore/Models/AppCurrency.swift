// ⌘
//  TinyStockCore/Models/AppCurrency.swift
//
//  Propósito: Moeda dos preços: a da região do aparelho (padrão) ou a escolhida em Ajustes > Moeda.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-12-23.
// ⌘

import Foundation
import Observation

// MARK: - Regras

/// Regras puras da moeda, sem ler preferência: dá para testar com qualquer região.
public enum AppCurrency {

    /// Usada só quando o aparelho não informa a região.
    public static let fallbackCode = "USD"

    /// Moedas oferecidas nos Ajustes. A da região do aparelho entra sozinha se não estiver aqui.
    public static let offeredCodes = [
        "AED", "AOA", "ARS", "AUD", "BOB", "BRL", "CAD", "CHF", "CLP", "CNY", "COP", "CVE", "CZK", "DKK",
        "EGP", "EUR", "GBP", "HKD", "HUF", "IDR", "ILS", "INR", "JPY", "KES", "KRW", "MAD", "MXN", "MYR",
        "MZN", "NGN", "NOK", "NZD", "PEN", "PHP", "PLN", "PYG", "RON", "SAR", "SEK", "SGD", "THB", "TRY",
        "TWD", "UAH", "USD", "UYU", "VND", "ZAR"
    ]

    /// Moeda da região do aparelho, não do idioma: iPhone em inglês no Brasil continua em real.
    public static func regionCode(locale: Locale = .autoupdatingCurrent) -> String {
        locale.currency?.identifier ?? fallbackCode
    }

    /// Moeda em uso: a escolhida, se for válida, ou a da região.
    public static func resolvedCode(selected: String?, locale: Locale = .autoupdatingCurrent) -> String {
        guard let selected, options(locale: locale).contains(selected) else {
            return regionCode(locale: locale)
        }
        return selected
    }

    /// Códigos da lista dos Ajustes, sem ordem de exibição.
    public static func options(locale: Locale = .autoupdatingCurrent) -> [String] {
        let region = regionCode(locale: locale)
        return offeredCodes.contains(region) ? offeredCodes : offeredCodes + [region]
    }

    /// Nome da moeda no idioma do aparelho, com inicial maiúscula para a lista ("Real brasileiro").
    public static func localizedName(for code: String, locale: Locale = .autoupdatingCurrent) -> String {
        guard let name = locale.localizedString(forCurrencyCode: code), let first = name.first else { return code }
        return String(first).uppercased(with: locale) + name.dropFirst()
    }

    /// Lista dos Ajustes em ordem alfabética do nome mostrado.
    public static func sortedOptions(locale: Locale = .autoupdatingCurrent) -> [String] {
        options(locale: locale)
            .map { (code: $0, name: localizedName(for: $0, locale: locale)) }
            .sorted { $0.name.compare($1.name, options: .caseInsensitive, range: nil, locale: locale) == .orderedAscending }
            .map(\.code)
    }

    /// Casas decimais da moeda: 2 no real e no dólar, 0 no iene e no won.
    public static func fractionDigits(for code: String) -> Int {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        return formatter.maximumFractionDigits
    }
}

// MARK: - Preferência

/// Moeda escolhida em Ajustes. É observável para as telas abertas atrás dos Ajustes redesenharem os
/// preços na hora: quem formata um valor dentro de uma View já passa a observar a escolha.
public final class CurrencyPreference: Observable, Sendable {

    public static let storageKey = "app.currencyCode"
    public static let shared = CurrencyPreference()

    private let registrar = ObservationRegistrar()
    /// O `UserDefaults` pode ser usado de qualquer thread, mas ainda não é marcado como Sendable.
    private nonisolated(unsafe) let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Código escolhido, ou nil no modo automático (moeda da região).
    public var selectedCode: String? {
        get {
            registrar.access(self, keyPath: \.selectedCode)
            return defaults.string(forKey: Self.storageKey)
        }
        set {
            registrar.withMutation(of: self, keyPath: \.selectedCode) {
                defaults.set(newValue, forKey: Self.storageKey)
            }
        }
    }
}
