// Theme.swift
// Decoded from the `theme` block in form.json.
// Hex strings are lazily converted to SwiftUI Color via a convenience extension.

import SwiftUI

struct Theme: Codable {
    let backgroundColor: String
    let textColor: String
    let borderColor: String
    let errorColor: String

    enum CodingKeys: String, CodingKey {
        case backgroundColor = "background_color"
        case textColor       = "text_color"
        case borderColor     = "border_color"
        case errorColor      = "error_color"
    }
}

// MARK: - SwiftUI Color helpers

extension Theme {
    var backgroundSwiftUIColor: Color { Color(hex: backgroundColor) ?? .white }
    var textSwiftUIColor: Color       { Color(hex: textColor)       ?? .primary }
    var borderSwiftUIColor: Color     { Color(hex: borderColor)     ?? .gray }
    var errorSwiftUIColor: Color      { Color(hex: errorColor)      ?? .red }
}

// MARK: - Color(hex:) initialiser

extension Color {
    /// Parses a 6-digit hex string like "#RRGGBB" or "RRGGBB".
    init?(hex: String) {
        let cleaned = hex.trimmingCharacters(in: .whitespacesAndNewlines)
                         .replacingOccurrences(of: "#", with: "")
        guard cleaned.count == 6,
              let value = UInt64(cleaned, radix: 16) else { return nil }

        let r = Double((value >> 16) & 0xFF) / 255
        let g = Double((value >>  8) & 0xFF) / 255
        let b = Double( value        & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
