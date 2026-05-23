// MultilineFieldView.swift
// Handles TEXT subtype MULTILINE using TextEditor.
// focusBinding — the parent's @FocusState binding (String? keyed by field ID).
// Keyboard toolbar is managed centrally by FormView — not here.

import SwiftUI

struct MultilineFieldView: View {

    @ObservedObject var vm: FieldViewModel
    let theme: Theme
    var focusBinding: FocusState<String?>.Binding

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 2) {
                Text(vm.field.label)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(theme.textSwiftUIColor)
                if vm.field.required {
                    Text("*")
                        .foregroundStyle(theme.errorSwiftUIColor)
                        .font(.subheadline)
                }
            }

            TextEditor(text: $vm.textValue)
                .frame(minHeight: 80)
                .padding(8)
                .scrollContentBackground(.hidden)
                .background(theme.backgroundSwiftUIColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(
                            vm.errorMessage != nil
                                ? theme.errorSwiftUIColor
                                : theme.borderSwiftUIColor,
                            lineWidth: 1
                        )
                )
                .foregroundStyle(theme.textSwiftUIColor)
                .focused(focusBinding, equals: vm.field.id)
                .onChange(of: vm.textValue) { _, newValue in
                    if let max = vm.field.maxLength, newValue.count > max {
                        vm.textValue = String(newValue.prefix(max))
                    }
                    if vm.errorMessage != nil { vm.errorMessage = nil }
                }

            if let error = vm.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(theme.errorSwiftUIColor)
            }
        }
    }
}
