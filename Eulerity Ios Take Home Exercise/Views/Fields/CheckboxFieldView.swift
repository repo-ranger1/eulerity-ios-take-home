// CheckboxFieldView.swift
// Renders a CHECKBOX field.
// Supports rich AttributedString labels: words matching a key in `metadata`
// become tappable links that open in Safari, coloured by `clickable_text_color`.

import SwiftUI

struct CheckboxFieldView: View {

    @ObservedObject var vm: FieldViewModel
    let theme: Theme

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button {
                vm.boolValue.toggle()
                if vm.errorMessage != nil { vm.errorMessage = nil }
            } label: {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: vm.boolValue ? "checkmark.square.fill" : "square")
                        .foregroundStyle(
                            vm.errorMessage != nil
                                ? theme.errorSwiftUIColor
                                : theme.textSwiftUIColor
                        )
                        .font(.body)

                    labelText
                        .multilineTextAlignment(.leading)
                }
            }
            .buttonStyle(.plain)

            if let error = vm.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(theme.errorSwiftUIColor)
            }
        }
    }

    // MARK: - Rich label

    /// Builds an AttributedString from the field label.
    /// Any word/phrase that exactly matches a key in `metadata` becomes a tappable link.
    @ViewBuilder
    private var labelText: some View {
        if let metadata = vm.field.metadata, !metadata.isEmpty {
            Text(richAttributedString(metadata: metadata))
                .font(.subheadline)
                .environment(\.openURL, OpenURLAction { url in
                    UIApplication.shared.open(url)
                    return .handled
                })
        } else {
            Text(vm.field.label)
                .font(.subheadline)
                .foregroundStyle(theme.textSwiftUIColor)
        }
    }

    private func richAttributedString(metadata: [String: String]) -> AttributedString {
        var attributed = AttributedString(vm.field.label)
        attributed.foregroundColor = UIColor(theme.textSwiftUIColor)

        let linkColor: UIColor = {
            if let hex = vm.field.clickableTextColor {
                return UIColor(Color(hex: hex) ?? .blue)
            }
            return .systemBlue
        }()

        for (phrase, urlString) in metadata {
            guard let url = URL(string: urlString),
                  let range = attributed.range(of: phrase) else { continue }
            attributed[range].link = url
            attributed[range].foregroundColor = linkColor
            attributed[range].underlineStyle = .single
        }

        return attributed
    }
}
