//
//  Slayken_CalculatorApp.swift
//  Slayken Calculator
//
//  Created by Tufan Cakir on 07.11.25.
//

import SwiftUI

@main
struct Slayken_CalculatorApp: App {
    @StateObject private var calculatorViewModel = CalculatorViewModel()
    @StateObject private var themeManager = ThemeManager()
    @StateObject private var profileManager = ProfileManager()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environmentObject(calculatorViewModel)
                .environmentObject(themeManager)
                .environmentObject(profileManager)
        }
    }
}
