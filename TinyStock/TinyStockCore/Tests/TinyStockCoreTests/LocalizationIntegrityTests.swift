// Proposito: Impedir divergencias entre as traducoes do app (todas comparadas com o ingles, a base).
// Created by Jonathas Motta (@jonathaxs) on 2026-09-09.

import Foundation
import Testing
@testable import TinyStockCore

struct LocalizationIntegrityTests {
    /// Todos os idiomas do app. O ingles e a base; os demais precisam ter as mesmas chaves.
    static let languages = [
        "en", "pt-BR", "da", "de", "en-GB", "es", "fr", "it", "ja",
        "ko", "nb", "nl", "pl", "pt-PT", "ro", "sv", "tr", "zh-Hans",
    ]

    @Test(arguments: languages)
    func idiomaTemAsMesmasChavesDoInglesETextosPreenchidos(language: String) throws {
        let english = try localization(named: "en")
        let translated = try localization(named: language)

        #expect(Set(english.keys).subtracting(translated.keys).isEmpty, "Faltam chaves em \(language)")
        #expect(Set(translated.keys).subtracting(english.keys).isEmpty, "Chaves sobrando em \(language)")
        for (key, value) in translated where value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            Issue.record("Texto vazio em \(language): \(key)")
        }
    }

    @Test(arguments: languages)
    func parametrosDeFormatacaoSaoOsMesmosDoIngles(language: String) throws {
        let english = try localization(named: "en")
        let translated = try localization(named: language)

        for key in english.keys {
            let expected = formatParameters(in: english[key, default: ""])
            let found = formatParameters(in: translated[key, default: ""])
            #expect(expected == found, "Parametros divergentes em \(language): \(key)")
        }
    }

    private func localization(named language: String) throws -> [String: String] {
        let url = try #require(Bundle.tinyStockCore.url(
            forResource: "Localizable",
            withExtension: "strings",
            subdirectory: nil,
            localization: language
        ))
        let data = try Data(contentsOf: url)
        return try #require(
            PropertyListSerialization.propertyList(from: data, format: nil) as? [String: String]
        )
    }

    /// Tipos dos parametros (%@, %d, %lld, %1$@...), em ordem. A traducao pode mudar a posicao, nao o tipo.
    private func formatParameters(in text: String) -> [String] {
        let expression = try? NSRegularExpression(pattern: "%(?:[0-9]+\\$)?(?:ll|l)?[@dfs]")
        let range = NSRange(text.startIndex..., in: text)
        return (expression?.matches(in: text, range: range) ?? []).compactMap { match in
            guard let range = Range(match.range, in: text) else { return nil }
            let parameter = String(text[range])
            return parameter.hasSuffix("@") || parameter.hasSuffix("s") ? "%@" : "%d"
        }.sorted()
    }
}
