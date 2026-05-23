// ToggleFieldView.swift
// Renders a TOGGLE field using SwiftUI Toggle, tinted with theme colors.

import SwiftUI

struct ToggleFieldView: View {

    @ObservedObject var vm: FieldViewModel
    let theme: Theme

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle(isOn: $vm.boolValue) {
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
            .tint(theme.textSwiftUIColor)
            .onChange(of: vm.boolValue) { _, _ in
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
