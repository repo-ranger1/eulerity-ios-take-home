// TextFieldView.swift
// Handles TEXT subtypes: PLAIN, NUMBER, URI, SECURE.
// focusBinding — the parent's @FocusState binding (String? keyed by field ID).
// Keyboard toolbar is managed centrally by FormView — not here.

import SwiftUI

struct TextFieldView: View {

    @ObservedObject var vm: FieldViewModel
    let theme: Theme
    var focusBinding: FocusState<String?>.Binding

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            fieldLabel

            inputField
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

    // MARK: - Input

    @ViewBuilder
    private var inputField: some View {
        if vm.field.subtype == .secure {
            SecureField(placeholder, text: $vm.textValue)
                .textFieldStyle(themedStyle)
                .focused(focusBinding, equals: vm.field.id)
        } else {
            TextField(placeholder, text: $vm.textValue)
                .keyboardType(keyboardType)
                .textInputAutocapitalization(autocapitalization)
                .autocorrectionDisabled(disableAutocorrect)
                .textFieldStyle(themedStyle)
                .focused(focusBinding, equals: vm.field.id)
        }
    }

    // MARK: - Label

    private var fieldLabel: some View {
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
    }

    // MARK: - Helpers

    private var placeholder: String { vm.field.placeholder ?? "" }

    private var keyboardType: UIKeyboardType {
        switch vm.field.subtype {
        case .number: return .decimalPad
        case .uri:    return .URL
        default:      return .default
        }
    }

    private var autocapitalization: TextInputAutocapitalization {
        vm.field.subtype == .uri ? .never : .sentences
    }

    private var disableAutocorrect: Bool {
        vm.field.subtype == .uri || vm.field.subtype == .secure
    }

    private var themedStyle: some TextFieldStyle {
        ThemedTextFieldStyle(theme: theme, hasError: vm.errorMessage != nil)
    }
}

// MARK: - Custom TextFieldStyle

struct ThemedTextFieldStyle: TextFieldStyle {
    let theme: Theme
    let hasError: Bool

    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration
            .padding(10)
            .background(theme.backgroundSwiftUIColor)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(hasError ? theme.errorSwiftUIColor : theme.borderSwiftUIColor, lineWidth: 1)
            )
            .foregroundStyle(theme.textSwiftUIColor)
    }
}
