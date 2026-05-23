// FieldViewModel.swift
// Holds the live UI state for a single form field.
// One instance is created per FormField and owned by FormViewModel.

import Foundation
import Combine

@MainActor
final class FieldViewModel: ObservableObject, Identifiable {

    // MARK: - Identity

    let field: FormField
    var id: String { field.id }

    // MARK: - State

    /// Text value — used by TEXT fields.
    @Published var textValue: String = ""

    /// Boolean value — used by TOGGLE and CHECKBOX fields.
    @Published var boolValue: Bool = false

    /// Selected option IDs — used by DROPDOWN fields.
    @Published var selectedOptionIDs: Set<String> = []

    /// Validation error shown below the field. Nil = no error.
    @Published var errorMessage: String? = nil

    // MARK: - Init

    init(field: FormField) {
        self.field = field

        // Pre-populate state from whatever default the JSON provides
        switch field.type {
        case .text:
            // "default_value": "Some string" — truncated to max_length if needed
            if let val = field.defaultTextValue {
                if let max = field.maxLength {
                    textValue = String(val.prefix(max))
                } else {
                    textValue = val
                }
            }
        case .dropdown:
            // "default_values": ["id1", "id2"]
            if let defaults = field.defaultValues {
                selectedOptionIDs = Set(defaults)
            }
        case .toggle:
            // "default_value": true
            boolValue = field.defaultBoolValue ?? false
        case .checkbox, .unknown:
            break
        }
    }

    // MARK: - Validation

    /// Validates the current value against the field's `required` rule and optional `regex`.
    /// Returns true if valid, false if not (and sets `errorMessage`).
    @discardableResult
    func validate() -> Bool {
        switch field.type {
        case .text:
            return validateText()
        case .dropdown:
            return validateRequired(!selectedOptionIDs.isEmpty)
        case .toggle:
            return validateRequired(boolValue)
        case .checkbox:
            return validateRequired(boolValue)
        case .unknown:
            errorMessage = nil
            return true
        }
    }

    // MARK: - Private validation helpers

    private func validateText() -> Bool {
        let trimmed = textValue.trimmingCharacters(in: .whitespacesAndNewlines)

        // 1. Required check
        if field.required && trimmed.isEmpty {
            errorMessage = field.errorMessage ?? "This field is required."
            return false
        }

        // 2. Regex check — only run if there's a non-empty value to test
        if !trimmed.isEmpty, let pattern = field.regex {
            guard isMatch(trimmed, pattern: pattern) else {
                errorMessage = field.errorMessage ?? "Invalid format."
                return false
            }
        }

        errorMessage = nil
        return true
    }

    private func validateRequired(_ condition: Bool) -> Bool {
        if field.required && !condition {
            errorMessage = field.errorMessage ?? "This field is required."
            return false
        }
        errorMessage = nil
        return true
    }

    /// Returns true if `value` fully matches `pattern` using NSRegularExpression.
    /// An invalid pattern is treated as no pattern (always passes).
    private func isMatch(_ value: String, pattern: String) -> Bool {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return true }
        let range = NSRange(value.startIndex..., in: value)
        return regex.firstMatch(in: value, range: range) != nil
    }

    // MARK: - Value export

    /// Returns the current value as a String suitable for the submission key-value log.
    var exportValue: String {
        switch field.type {
        case .text:
            return textValue
        case .dropdown:
            let labels = field.options?
                .filter { selectedOptionIDs.contains($0.id) }
                .map(\.label) ?? []
            return labels.joined(separator: ", ")
        case .toggle, .checkbox:
            return boolValue ? "true" : "false"
        case .unknown:
            return ""
        }
    }
}
