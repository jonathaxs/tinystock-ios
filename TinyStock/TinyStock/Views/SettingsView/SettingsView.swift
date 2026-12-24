// ⌘
//  TinyStock/Views/SettingsView/SettingsView.swift
//
//  Propósito: Página de Ajustes (empurrada no stack raiz): lojas, sistema, aparência e sobre. No layout
//             largo (iPad, iPhone Duo aberto) fica como os Ajustes do iPad: lista à esquerda e a página
//             escolhida à direita.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-09-08.
// ⌘

import SwiftData
import SwiftUI
import TinyStockCore
import UIKit

/// Páginas dos Ajustes, na ordem da lista. Cada uma tem o título, o ícone de vidro e a cor.
enum SettingsPage: Hashable, CaseIterable, Identifiable {
    case stores
    case notifications, calendar, backup, currency
    case colors, widgets
    case about, privacy

    var id: Self { self }

    var titleKey: String {
        switch self {
        case .stores:        return "stores.title"
        case .notifications: return "notifications.title"
        case .calendar:      return "settings.calendar.title"
        case .backup:        return "settings.backup.title"
        case .currency:      return "settings.currency.title"
        case .colors:        return "settings.appearance.title"
        case .widgets:       return "widgets.title"
        case .about:         return "settings.about.title"
        case .privacy:       return "settings.privacy.title"
        }
    }

    /// Páginas feitas com List ou Form; as outras usam ScrollView e já têm margem própria.
    var usesList: Bool {
        switch self {
        case .colors, .widgets: return false
        default:                return true
        }
    }

    var symbol: String {
        switch self {
        case .stores:        return "storefront"
        case .notifications: return "bell.badge"
        case .calendar:      return "calendar.badge.plus"
        case .backup:        return "externaldrive"
        case .currency:      return "banknote"
        case .colors:        return "circle.lefthalf.filled"
        case .widgets:       return "square.on.square"
        case .about:         return "info.circle"
        case .privacy:       return "hand.raised"
        }
    }

    var color: Color {
        switch self {
        case .stores:          return .orange
        case .notifications:   return .red
        case .calendar:        return .red
        case .backup, .about:  return .gray
        case .currency:        return .green
        case .colors:          return .pink
        case .widgets:         return .indigo
        case .privacy:         return .blue
        }
    }
}

struct SettingsView: View {
    @AppStorage(AppAccentColor.storageKey) private var accentColorRaw = AppAccentColor.defaultColor.rawValue
    @Environment(\.openURL) private var openURL
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Query private var selectedStores: [StoreProfile]
    private let storeID: UUID

    /// Página aberta à direita no layout largo.
    @State private var widePage: SettingsPage = .stores

    init(storeID: UUID) {
        self.storeID = storeID
        _selectedStores = Query(filter: #Predicate<StoreProfile> { $0.id == storeID })
    }

    private var accentColor: Color {
        (AppAccentColor(rawValue: accentColorRaw) ?? .defaultColor).color
    }

    /// Mesma regra do Nutshell: iPad e iPhone Duo aberto.
    private func isWide(_ width: CGFloat) -> Bool {
        width >= 700 || (horizontalSizeClass == .regular && width >= 560)
    }

    /// Largura máxima do conteúdo das páginas, a mesma de Aparência e Widgets.
    private static let pageMaxWidth: CGFloat = 600

    /// Margem lateral das páginas com List no layout largo: no mínimo a padrão e, com espaço sobrando,
    /// cartões centralizados na mesma largura das páginas com ScrollView.
    private static func listPageMargin(paneWidth: CGFloat) -> CGFloat {
        max(AppStyle.horizontalPadding, (paneWidth - pageMaxWidth) / 2 + AppStyle.horizontalPadding)
    }

    var body: some View {
        GeometryReader { geo in
            if isWide(geo.size.width) {
                let listWidth: CGFloat = geo.size.width < 744 ? 300 : 340
                let pageMargin = Self.listPageMargin(paneWidth: geo.size.width - listWidth - 1)
                // As páginas que empilham outras (ex.: Lojas > loja) empilham no stack raiz, em tela cheia.
                HStack(spacing: 0) {
                    settingsList(wide: true)
                        .frame(width: listWidth)
                        // Encostada na divisória, a List fica sem margem desse lado: margem explícita nos dois.
                        .contentMargins(.leading, AppStyle.horizontalPadding + geo.safeAreaInsets.leading,
                                        for: .scrollContent)
                        .contentMargins(.trailing, AppStyle.horizontalPadding, for: .scrollContent)
                    Divider()
                        .ignoresSafeArea()
                    // Título da página pequeno na barra, para não brigar com o "Ajustes" da lista.
                    destination(for: widePage)
                        .navigationBarTitleDisplayMode(.inline)
                        .id(widePage)
                        // A margem da List conta da borda da tela, por isso soma a área segura da direita
                        // (barra lateral do iPhone Duo aberto). nil mantém a margem das páginas com ScrollView.
                        .contentMargins(.leading, widePage.usesList ? pageMargin : nil, for: .scrollContent)
                        .contentMargins(.trailing,
                                        widePage.usesList ? pageMargin + geo.safeAreaInsets.trailing : nil,
                                        for: .scrollContent)
                        .frame(maxWidth: .infinity)
                }
            } else {
                settingsList(wide: false)
            }
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(String(localized: "tab.settings", bundle: .tinyStockCore))
        // No iOS 18 o voltar mostraria o titulo escondido da Inicio; assim fica so a seta, como no iOS 26.
        .toolbarRole(.editor)
    }

    // MARK: - Lista

    private func settingsList(wide: Bool) -> some View {
        List {
            // No layout largo a barra mostra o título da página da direita; o "Ajustes" fica no topo da lista.
            if wide {
                Text(String(localized: "tab.settings", bundle: .tinyStockCore))
                    .font(.largeTitle.bold())
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 0))
                    .accessibilityAddTraits(.isHeader)
            }

            Section(header: sectionHeader("stores.title")) {
                row(.stores, wide: wide) { storeLabel }
            }

            Section(header: sectionHeader("settings.section.system")) {
                ForEach([SettingsPage.notifications, .calendar, .backup, .currency]) { page in
                    row(page, wide: wide) { pageLabel(page) }
                }
                languageButton
            }

            // Seção Visual: Aparência (modo claro/escuro e cor de destaque) e Widgets, como no Nutshell.
            Section(header: sectionHeader("settings.section.visual")) {
                row(.colors, wide: wide) { pageLabel(.colors) }
                row(.widgets, wide: wide) { pageLabel(.widgets) }
            }

            Section(header: sectionHeader("settings.section.about")) {
                ForEach([SettingsPage.about, .privacy]) { page in
                    row(page, wide: wide) { pageLabel(page) }
                }
            }
        }
    }

    private func sectionHeader(_ key: String) -> some View {
        Text(String(localized: String.LocalizationValue(key), bundle: .tinyStockCore))
            .foregroundStyle(accentColor)
    }

    private func pageLabel(_ page: SettingsPage) -> some View {
        Label {
            Text(String(localized: String.LocalizationValue(page.titleKey), bundle: .tinyStockCore))
        } icon: {
            GlassIcon(systemName: page.symbol, color: page.color)
        }
        .foregroundStyle(.primary)
    }

    /// Foto e nome da loja atual, com "Gerenciar lojas" embaixo.
    private var storeLabel: some View {
        HStack(spacing: 12) {
            StoreImageView(imageData: selectedStores.first?.displayPhoto)
            VStack(alignment: .leading, spacing: 2) {
                Text(selectedStores.first?.name ?? StoreProfileService.localizedDefaultName)
                    .foregroundStyle(.primary)
                Text(String(localized: "settings.store.manage", bundle: .tinyStockCore))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    /// Idioma abre os Ajustes do iOS na página do TinyStock (onde fica o "Idioma preferido").
    private var languageButton: some View {
        Button {
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
            openURL(url)
        } label: {
            HStack {
                Label {
                    Text(String(localized: "settings.language", bundle: .tinyStockCore))
                } icon: {
                    GlassIcon(systemName: "globe", color: .blue)
                }
                .foregroundStyle(.primary)
                Spacer()
                Image(systemName: "arrow.up.forward.app")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .foregroundStyle(.primary)
        .accessibilityHint(String(localized: "settings.language.hint", bundle: .tinyStockCore))
    }

    /// No iPhone empurra a página; no layout largo só troca a página da direita e marca a linha.
    @ViewBuilder
    private func row(_ page: SettingsPage, wide: Bool, @ViewBuilder label: () -> some View) -> some View {
        if wide {
            let isSelected = widePage == page
            Button {
                widePage = page
            } label: {
                label()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .listRowBackground(isSelected ? accentColor.opacity(0.18) : Color(.secondarySystemGroupedBackground))
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        } else {
            // Por valor: a pagina so e montada ao abrir. Com o destino montado junto da lista, o iOS 18
            // refazia a lista sem parar ao tocar numa linha.
            NavigationLink(value: AppRoute.settingsPage(page)) {
                label()
            }
        }
    }

    private func destination(for page: SettingsPage) -> some View {
        SettingsPageView(page: page, storeID: storeID)
    }
}

/// Uma página dos Ajustes, aberta ao lado da lista (layout largo) ou empilhada no stack raiz (iPhone).
struct SettingsPageView: View {
    let page: SettingsPage
    let storeID: UUID

    var body: some View {
        switch page {
        case .stores:        StoresView()
        case .notifications: NotificationSettingsView()
        case .calendar:      CalendarExportSettingsView()
        case .backup:        BackupSettingsView(storeID: storeID)
        case .currency:      CurrencySettingsView()
        case .colors:        ColorSettingsView()
        case .widgets:       WidgetSettingsView()
        case .about:         AboutView()
        case .privacy:       PrivacyView()
        }
    }
}

#Preview {
    NavigationStack { SettingsView(storeID: UUID()) }
        .modelContainer(for: [StoreProfile.self], inMemory: true)
}
