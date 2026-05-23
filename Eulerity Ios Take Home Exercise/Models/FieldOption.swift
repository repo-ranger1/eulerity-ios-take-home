// FieldOption.swift
// Represents a single selectable option inside a DROPDOWN field.

import Foundation

struct FieldOption: Codable, Identifiable, Hashable {
    let id: String
    let label: String
}
