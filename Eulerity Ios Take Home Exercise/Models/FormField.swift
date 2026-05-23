// FormField.swift
// Represents a single field descriptor decoded from the `fields` array.
// Unknown `type` values decode to `.unknown` — never crash.

import Foundation

// MARK: - FieldType

enum FieldType: String, Codable {
    case text     = "TEXT"
    case dropdown = "DROPDOWN"
    case toggle   = "TOGGLE"
    case checkbox = "CHECKBOX"
    case unknown

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = FieldType(rawValue: raw) ?? .unknown
    }
}

// MARK: - FieldSubtype

enum FieldSubtype: String, Codable {
    case plain     = "PLAIN"
    case multiline = "MULTILINE"
    case number    = "NUMBER"
    case uri       = "URI"
    case secure    = "SECURE"
    case unknown

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = FieldSubtype(rawValue: raw) ?? .unknown
    }
}

// MARK: - FormField

struct FormField: Decodable, Identifiable {
    let id: String
    let order: Int
    let type: FieldType
    let subtype: FieldSubtype?
    let label: String
    let placeholder: String?
    let maxLength: Int?
    let required: Bool
    let errorMessage: String?

    // DROPDOWN specific
    let options: [FieldOption]?
    let allowMultiple: Bool
    /// Array of pre-selected option IDs for DROPDOWN fields.
    let defaultValues: [String]?

    // TEXT / TOGGLE specific
    /// Optional regex pattern string for TEXT fields.
    let regex: String?
    /// Default string value for TEXT fields (singular "default_value" in JSON).
    let defaultTextValue: String?
    /// Default boolean value for TOGGLE fields (singular "default_value" in JSON).
    let defaultBoolValue: Bool?

    // CHECKBOX specific
    let metadata: [String: String]?
    let clickableTextColor: String?

    enum CodingKeys: String, CodingKey {
        case id, order, type = "type", subtype, label, placeholder
        case maxLength          = "max_length"
        case required
        case errorMessage       = "error_message"
        case options
        case allowMultiple      = "allow_multiple"
        case defaultValues      = "default_values"
        case defaultValue       = "default_value"
        case regex
        case metadata
        case clickableTextColor = "clickable_text_color"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id             = try c.decode(String.self,       forKey: .id)
        order          = try c.decode(Int.self,          forKey: .order)
        type           = try c.decode(FieldType.self,    forKey: .type)
        subtype        = try c.decodeIfPresent(FieldSubtype.self,    forKey: .subtype)
        label          = try c.decode(String.self,       forKey: .label)
        placeholder    = try c.decodeIfPresent(String.self,          forKey: .placeholder)
        maxLength      = try c.decodeIfPresent(Int.self,             forKey: .maxLength)
        required       = (try? c.decode(Bool.self,       forKey: .required)) ?? false
        errorMessage   = try c.decodeIfPresent(String.self,          forKey: .errorMessage)
        options        = try c.decodeIfPresent([FieldOption].self,   forKey: .options)
        allowMultiple  = (try? c.decode(Bool.self,       forKey: .allowMultiple)) ?? false
        defaultValues  = try c.decodeIfPresent([String].self,        forKey: .defaultValues)
        regex          = try c.decodeIfPresent(String.self,          forKey: .regex)
        metadata       = try c.decodeIfPresent([String: String].self, forKey: .metadata)
        clickableTextColor = try c.decodeIfPresent(String.self,      forKey: .clickableTextColor)

        // "default_value" can be a String (TEXT) or Bool (TOGGLE) — try both defensively
        defaultTextValue = try? c.decode(String.self, forKey: .defaultValue)
        defaultBoolValue = try? c.decode(Bool.self,   forKey: .defaultValue)
    }
}
