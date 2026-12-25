//
//  Theme.swift
//  HardCopy
//

import SwiftUI
import UIKit

/// The paper, ink and highlighter colors of the app icon.
/// They follow the system's light and dark appearance.
enum Theme {
    static let screenUIColor = adaptive(light: 0xF8F4EC, dark: 0x1A1917)
    static let cardUIColor = adaptive(light: 0xFFFFFF, dark: 0x2A2825)
    static let mutedTextUIColor = adaptive(light: 0x625C52, dark: 0xB8B0A2)
    /// Marks picked text, which keeps the label color.
    static let highlightUIColor = adaptive(light: 0xF7DC62, dark: 0x6B5600)
    static let buttonUIColor = adaptive(light: 0x1A1917, dark: 0xF8F4EC)
    static let buttonTextUIColor = adaptive(light: 0xFFFFFF, dark: 0x1A1917)

    static let screen = Color(uiColor: screenUIColor)
    static let card = Color(uiColor: cardUIColor)
    static let mutedText = Color(uiColor: mutedTextUIColor)
    static let highlight = Color(uiColor: highlightUIColor)
    static let button = Color(uiColor: buttonUIColor)
    static let buttonText = Color(uiColor: buttonTextUIColor)

    // The same in both appearances
    static let ink = Color(uiColor: color(0x1A1917))
    static let yellow = Color(uiColor: color(0xF4CF2F))

    private static func adaptive(light: Int, dark: Int) -> UIColor {
        UIColor { color($0.userInterfaceStyle == .dark ? dark : light) }
    }

    private static func color(_ hex: Int) -> UIColor {
        UIColor(
            red: CGFloat(hex >> 16 & 0xFF) / 255,
            green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

struct MainButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.buttonText)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .padding(.horizontal, 24)
            .background(Theme.button, in: RoundedRectangle(cornerRadius: 16))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}
