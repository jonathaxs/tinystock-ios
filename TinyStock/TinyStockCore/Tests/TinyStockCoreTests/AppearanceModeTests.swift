// ⌘
//  TinyStockCoreTests/AppearanceModeTests.swift
//
//  Propósito: Garantir o padrão (dispositivo) e o esquema de cores de cada modo de aparência.
//
//  Created by Jonathas Motta (@jonathaxs) on 2026-12-20.
// ⌘

import SwiftUI
import Testing
@testable import TinyStockCore

struct AppearanceModeTests {

    @Test func defaultFollowsDevice() {
        #expect(AppearanceMode.defaultMode == .system)
        #expect(AppearanceMode.system.colorScheme == nil)
    }

    @Test func lightAndDarkForceTheScheme() {
        #expect(AppearanceMode.light.colorScheme == .light)
        #expect(AppearanceMode.dark.colorScheme == .dark)
    }

    @Test func everyModeHasTitle() {
        for mode in AppearanceMode.allCases {
            #expect(!mode.title.isEmpty)
            #expect(!mode.title.hasPrefix("settings."))
        }
    }
}
