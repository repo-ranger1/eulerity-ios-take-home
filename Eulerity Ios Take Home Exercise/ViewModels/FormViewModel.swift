// FormViewModel.swift
// Central ObservableObject for the entire form.
// Responsibilities: load schema, own FieldViewModels, run validation, handle submission.

import Foundation
import Combine

@MainActor
final class FormViewModel: ObservableObject {

    // MARK: - Published state

    @Published private(set) var schema: FormSchema?
    @Published private(set) var fieldViewModels: [FieldViewModel] = []
    @Published private(set) var loadError: String?
    @Published var showSubmissionAlert: Bool = false
    @Published private(set) var submissionSummary: String = ""

    // MARK: - Dependencies

    private let loader: JSONLoading

    // MARK: - Init

    init(loader: JSONLoading = JSONLoader.shared) {
        self.loader = loader
        loadForm()
    }

    // MARK: - Load

    private func loadForm() {
        do {
            let loaded = try loader.load(FormSchema.self, from: "form")
            schema = loaded
            fieldViewModels = loaded.sortedFields.map { FieldViewModel(field: $0) }
        } catch {
            loadError = error.localizedDescription
        }
    }

    // MARK: - Computed helpers

    var formTitle: String { schema?.formTitle ?? "" }
    var theme: Theme? { schema?.theme }

    // MARK: - Validation & Submission

    /// Validates all fields. Shows alert on success; surfaces errors inline on failure.
    func submitTapped() {
        let allValid = fieldViewModels
            .map { $0.validate() }   // map (not allSatisfy) to validate every field, not short-circuit
            .allSatisfy { $0 }

        guard allValid else { return }

        let pairs = fieldViewModels.map { vm in
            "\(vm.field.id): \(vm.exportValue)"
        }.joined(separator: "\n")

        submissionSummary = pairs
        showSubmissionAlert = true

        // Also print to Xcode console as required by the spec
        print("=== Form Submission ===")
        print(pairs)
        print("=======================")
    }
}
