// DropdownFieldView.swift
// Single-select: SwiftUI Picker in .menu style.
// Multi-select (allow_multiple): list of tappable option rows with checkmarks.

import SwiftUI

struct DropdownFieldView: View {

    @ObservedObject var vm: FieldViewModel
    let theme: Theme

    private var options: [FieldOption] { vm.field.options ?? [] }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            fieldLabel

            if vm.field.allowMultiple {
                multiSelectBody
            } else {
                singleSelectBody
            }

            if let error = vm.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(theme.errorSwiftUIColor)
            }
        }
    }

    // MARK: - Single select

    private var singleSelectBody: some View {
        Menu {
            ForEach(options) { option in
                Button(option.label) {
                    vm.selectedOptionIDs = [option.id]
                    vm.errorMessage = nil
                }
            }
        } label: {
            HStack {
                Text(selectedLabel)
                    .foregroundStyle(
                        vm.selectedOptionIDs.isEmpty
                            ? theme.borderSwiftUIColor
                            : theme.textSwiftUIColor
                    )
                Spacer()
                Image(systemName: "chevron.down")
                    .foregroundStyle(theme.borderSwiftUIColor)
            }
            .padding(10)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(
                        vm.errorMessage != nil
                            ? theme.errorSwiftUIColor
                            : theme.borderSwiftUIColor,
                        lineWidth: 1
                    )
            )
        }
    }

    private var selectedLabel: String {
        guard let id = vm.selectedOptionIDs.first,
              let option = options.first(where: { $0.id == id }) else {
            return vm.field.placeholder ?? "Select an option"
        }
        return option.label
    }

    // MARK: - Multi select

    private var multiSelectBody: some View {
        VStack(spacing: 0) {
            ForEach(options) { option in
                Button {
                    toggleOption(option.id)
                } label: {
                    HStack {
                        Image(systemName: vm.selectedOptionIDs.contains(option.id)
                              ? "checkmark.square.fill"
                              : "square")
                            .foregroundStyle(theme.textSwiftUIColor)
                        Text(option.label)
                            .foregroundStyle(theme.textSwiftUIColor)
                        Spacer()
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 10)
                }
                if option.id != options.last?.id {
                    Divider()
                }
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(
                    vm.errorMessage != nil
                        ? theme.errorSwiftUIColor
                        : theme.borderSwiftUIColor,
                    lineWidth: 1
                )
        )
    }

    private func toggleOption(_ id: String) {
        if vm.selectedOptionIDs.contains(id) {
            vm.selectedOptionIDs.remove(id)
        } else {
            vm.selectedOptionIDs.insert(id)
        }
        if vm.errorMessage != nil { vm.errorMessage = nil }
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
}
