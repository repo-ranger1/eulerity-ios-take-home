// ThemedButton.swift
// Full-width primary action button styled from the Theme.

import SwiftUI

struct ThemedButton: View {

    let title: String
    let theme: Theme
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(theme.textSwiftUIColor)
                .foregroundStyle(theme.backgroundSwiftUIColor)
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }
}
