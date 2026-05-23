// FormSchema.swift
// Root model that maps 1-to-1 with the top level of form.json.
// `sortedFields` returns fields ordered by their `order` integer — not array position.

import Foundation

struct FormSchema: Decodable {
    let theme: Theme
    let formTitle: String
    let fields: [FormField]

    enum CodingKeys: String, CodingKey {
        case theme
        case formTitle = "form_title"
        case fields
    }

    /// Fields sorted by `order` ascending, with `.unknown` types filtered out.
    var sortedFields: [FormField] {
        fields
            .filter { $0.type != .unknown }
            .sorted { $0.order < $1.order }
    }
}
