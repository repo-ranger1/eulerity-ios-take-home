// FormView.swift
// Root screen. Owns @FocusState and the single keyboard toolbar for all text fields.

import SwiftUI

struct FormView: View {

    @StateObject private var viewModel = FormViewModel()
    @FocusState private var focusedFieldID: String?

    var body: some View {
        Group {
            if let error = viewModel.loadError {
                errorState(message: error)
            } else if let theme = viewModel.theme {
                formContent(theme: theme)
            } else {
                ProgressView()
            }
        }
    }

    // MARK: - Form content

    private func formContent(theme: Theme) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                Text(viewModel.formTitle)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(theme.textSwiftUIColor)
                    .padding(.top, 8)

                ForEach(viewModel.fieldViewModels) { fieldVM in
                    fieldRow(fieldVM: fieldVM, theme: theme)
                }

                ThemedButton(title: "Save", theme: theme) {
                    focusedFieldID = nil
                    viewModel.submitTapped()
                }
                .padding(.top, 8)
            }
            .padding(20)
        }
        // ONE toolbar for the entire form — reads focusedFieldID to show correct button
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                if let currentID = focusedFieldID,
                   let nextID = nextFocusableID(after: currentID) {
                    Button("Next") { focusedFieldID = nextID }
                } else {
                    Button("Done") { focusedFieldID = nil }
                }
            }
        }
        .background(theme.backgroundSwiftUIColor.ignoresSafeArea())
        .onTapGesture { focusedFieldID = nil }
        .alert("Submission", isPresented: $viewModel.showSubmissionAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.submissionSummary)
        }
    }

    // MARK: - Field dispatcher

    @ViewBuilder
    private func fieldRow(fieldVM: FieldViewModel, theme: Theme) -> some View {
        switch fieldVM.field.type {
        case .text:
            if fieldVM.field.subtype == .multiline {
                MultilineFieldView(
                    vm: fieldVM,
                    theme: theme,
                    focusBinding: $focusedFieldID
                )
            } else {
                TextFieldView(
                    vm: fieldVM,
                    theme: theme,
                    focusBinding: $focusedFieldID
                )
            }
        case .dropdown:
            DropdownFieldView(vm: fieldVM, theme: theme)
        case .toggle:
            ToggleFieldView(vm: fieldVM, theme: theme)
        case .checkbox:
            CheckboxFieldView(vm: fieldVM, theme: theme)
        case .unknown:
            EmptyView()
        }
    }

    // MARK: - Focus helpers

    /// Returns the ID of the next focusable TEXT/MULTILINE field after `currentID`.
    /// nil means the current field is the last one — show "Done".
    private func nextFocusableID(after currentID: String) -> String? {
        let focusable = viewModel.fieldViewModels.filter { $0.field.type == .text }
        guard let idx = focusable.firstIndex(where: { $0.id == currentID }),
              idx + 1 < focusable.count else { return nil }
        return focusable[idx + 1].id
    }

    // MARK: - Error state

    private func errorState(message: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundStyle(.red)
            Text("Failed to load form")
                .font(.headline)
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }
}

#Preview {
    FormView()
}
