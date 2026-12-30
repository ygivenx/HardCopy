//
//  HardCopyApp.swift
//  HardCopy
//
//  Created by rsingh on 3/26/25.
//

import SwiftUI

@main
struct HardCopyApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(TestMode.usesDarkMode ? .dark : nil)
        }
    }
}
