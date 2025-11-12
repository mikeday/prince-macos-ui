//
//  PrinceUIApp.swift
//  PrinceUI
//
//  Created by Michael Day on 10/11/2025.
//

import SwiftUI

@main
struct PrinceUIApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }

        Settings {
            PreferencesView()
        }
        .windowResizability(.contentSize)
    }
}
