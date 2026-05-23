// FormParserTests.swift
// XCTest suite verifying JSON parsing correctness and edge-case resilience.
// Run via Product → Test (⌘U) after adding this file to the Unit Test target.

import XCTest
@testable import Eulerity_Ios_Take_Home_Exercise
import SwiftUI

@MainActor
final class FormParserTests: XCTestCase {

    // MARK: - Helpers

    private func decode(_ json: String) throws -> FormSchema {
        let data = Data(json.utf8)
        return try JSONDecoder().decode(FormSchema.self, from: data)
    }

    private let baseTheme = """
    "theme": {
      "background_color": "#FFFFFF",
      "text_color": "#111827",
      "border_color": "#D1D5D8",
      "error_color": "#B01D5B"
    }
    """

    /// Inline copy of the all-in-one payload. Avoids any dependency on form.json
    /// being present in the test bundle's Copy Bundle Resources phase.
    private var allInOneSchema: FormSchema {
        get throws {
            let json = """
            {
              "theme": {
                "background_color": "#121212",
                "text_color": "#E0E0E0",
                "border_color": "#333333",
                "error_color": "#CF6679"
              },
              "form_title": "Comprehensive Campaign Setup",
              "fields": [
                {
                  "id": "ad_networks", "order": 4, "type": "DROPDOWN",
                  "label": "Ad Networks", "allow_multiple": true,
                  "error_message": "Please select at least one network.", "required": true,
                  "options": [
                    { "id": "net_google", "label": "Google Search" },
                    { "id": "net_meta",   "label": "Meta Platforms" },
                    { "id": "net_tiktok", "label": "TikTok" }
                  ]
                },
                {
                  "id": "accept_legal", "order": 10, "type": "CHECKBOX",
                  "label": "I have read and agree to the Terms of Service and Privacy Policy.",
                  "error_message": "You must accept the legal terms to launch.", "required": true,
                  "metadata": {
                    "Terms of Service": "https://example.com/terms",
                    "Privacy Policy": "https://example.com/privacy"
                  },
                  "clickable_text_color": "#BB86FC"
                },
                {
                  "id": "campaign_name", "order": 1, "type": "TEXT", "subtype": "PLAIN",
                  "label": "Campaign Name",
                  "default_value": "Summer Sale 2026 - Extended Promotional Edition",
                  "max_length": 20,
                  "error_message": "Name is required and cannot exceed 20 characters.",
                  "required": true
                },
                {
                  "id": "brand_color", "order": 6, "type": "COLOR_PICKER",
                  "label": "Primary Brand Color", "required": true
                },
                {
                  "id": "daily_budget", "order": 2, "type": "TEXT", "subtype": "NUMBER",
                  "label": "Daily Budget ($)", "placeholder": "0.00",
                  "error_message": "Budget is required.", "required": true
                },
                {
                  "id": "enable_ai_opt", "order": 8, "type": "TOGGLE",
                  "label": "Enable AI Bidding Optimization",
                  "default_value": true, "required": false
                },
                {
                  "id": "billing_account", "order": 5, "type": "DROPDOWN",
                  "label": "Billing Account", "required": true, "options": []
                },
                {
                  "id": "admin_password", "order": 9, "type": "TEXT", "subtype": "SECURE",
                  "label": "Admin Password",
                  "error_message": "Password validation required.", "required": true
                },
                {
                  "id": "destination_url", "order": 3, "type": "TEXT", "subtype": "URI",
                  "label": "Destination URL", "placeholder": "https://", "required": true
                }
              ]
            }
            """
            return try JSONDecoder().decode(FormSchema.self, from: Data(json.utf8))
        }
    }

    // MARK: - Theme parsing

    func test_theme_hexColorsDecodeCorrectly() async throws {
        let json = """
        {
          \(baseTheme),
          "form_title": "Test",
          "fields": []
        }
        """
        let schema = try decode(json)
        XCTAssertEqual(schema.theme.backgroundColor, "#FFFFFF")
        XCTAssertEqual(schema.theme.textColor, "#111827")
        XCTAssertEqual(schema.theme.borderColor, "#D1D5D8")
        XCTAssertEqual(schema.theme.errorColor, "#B01D5B")
    }

    func test_color_validHexParsesToNonNil() async {
        XCTAssertNotNil(Color(hex: "#FFFFFF"))
        XCTAssertNotNil(Color(hex: "111827"))   // no hash prefix
    }

    func test_color_invalidHexReturnsNil() async {
        XCTAssertNil(Color(hex: "ZZZZZZ"))
        XCTAssertNil(Color(hex: "#FFF"))        // 3-digit shorthand not supported
        XCTAssertNil(Color(hex: ""))
    }

    // MARK: - Field ordering

    func test_sortedFields_orderedByOrderNotArrayIndex() async throws {
        let json = """
        {
          \(baseTheme),
          "form_title": "Test",
          "fields": [
            { "id": "b", "order": 2, "type": "TOGGLE",   "label": "B", "required": false },
            { "id": "a", "order": 1, "type": "CHECKBOX",  "label": "A", "required": false },
            { "id": "c", "order": 3, "type": "TEXT",      "label": "C", "required": false }
          ]
        }
        """
        let schema = try decode(json)
        let ids = schema.sortedFields.map(\.id)
        XCTAssertEqual(ids, ["a", "b", "c"])
    }

    // MARK: - Unknown type filtering

    func test_unknownType_filteredFromSortedFields() async throws {
        let json = """
        {
          \(baseTheme),
          "form_title": "Test",
          "fields": [
            { "id": "known",   "order": 1, "type": "TOGGLE",       "label": "Known",   "required": false },
            { "id": "unknown", "order": 2, "type": "DATE_PICKER",   "label": "Unknown", "required": false }
          ]
        }
        """
        let schema = try decode(json)
        XCTAssertEqual(schema.sortedFields.count, 1)
        XCTAssertEqual(schema.sortedFields.first?.id, "known")
    }

    func test_unknownType_doesNotThrow() async {
        let json = """
        {
          \(baseTheme),
          "form_title": "Test",
          "fields": [
            { "id": "x", "order": 1, "type": "TOTALLY_MADE_UP", "label": "X", "required": false }
          ]
        }
        """
        XCTAssertNoThrow(try decode(json))
    }

    // MARK: - Optional fields

    func test_missingPlaceholder_defaultsToNil() async throws {
        let json = """
        {
          \(baseTheme),
          "form_title": "Test",
          "fields": [
            { "id": "f", "order": 1, "type": "TEXT", "label": "Field", "required": false }
          ]
        }
        """
        let schema = try decode(json)
        XCTAssertNil(schema.sortedFields.first?.placeholder)
    }

    func test_missingMaxLength_defaultsToNil() async throws {
        let json = """
        {
          \(baseTheme),
          "form_title": "Test",
          "fields": [
            { "id": "f", "order": 1, "type": "TEXT", "label": "Field", "required": false }
          ]
        }
        """
        let schema = try decode(json)
        XCTAssertNil(schema.sortedFields.first?.maxLength)
    }

    func test_missingRequired_defaultsToFalse() async throws {
        let json = """
        {
          \(baseTheme),
          "form_title": "Test",
          "fields": [
            { "id": "f", "order": 1, "type": "TEXT", "label": "Field" }
          ]
        }
        """
        let schema = try decode(json)
        XCTAssertFalse(schema.sortedFields.first!.required)
    }

    func test_missingAllowMultiple_defaultsToFalse() async throws {
        let json = """
        {
          \(baseTheme),
          "form_title": "Test",
          "fields": [
            { "id": "d", "order": 1, "type": "DROPDOWN", "label": "D",
              "options": [{ "id": "o1", "label": "Opt 1" }] }
          ]
        }
        """
        let schema = try decode(json)
        XCTAssertFalse(schema.sortedFields.first!.allowMultiple)
    }

    // MARK: - Dropdown default_values

    func test_dropdown_defaultValuesPrePopulated() async throws {
        let json = """
        {
          \(baseTheme),
          "form_title": "Test",
          "fields": [
            {
              "id": "nets", "order": 1, "type": "DROPDOWN", "label": "Networks",
              "required": false,
              "allow_multiple": true,
              "default_values": ["net_meta"],
              "options": [
                { "id": "net_google", "label": "Google" },
                { "id": "net_meta",   "label": "Meta" }
              ]
            }
          ]
        }
        """
        let schema = try decode(json)
        let field = try XCTUnwrap(schema.sortedFields.first)
        let vm = FieldViewModel(field: field)
        XCTAssertTrue(vm.selectedOptionIDs.contains("net_meta"))
        XCTAssertFalse(vm.selectedOptionIDs.contains("net_google"))
    }

    // MARK: - Regex field parsing

    func test_regexField_decodesCorrectly() async throws {
        let json = """
        {
          \(baseTheme),
          "form_title": "Test",
          "fields": [
            {
              "id": "budget", "order": 1, "type": "TEXT", "subtype": "NUMBER",
              "label": "Budget", "required": true,
              "regex": "^[0-9]+(\\\\.[0-9]{1,2})?$",
              "error_message": "Invalid amount."
            }
          ]
        }
        """
        let schema = try decode(json)
        let field = try XCTUnwrap(schema.sortedFields.first)
        XCTAssertNotNil(field.regex)
    }

    // MARK: - FieldViewModel validation

    func test_validation_requiredTextField_emptyFails() async {
        let field = makeTextField(required: true)
        let vm = FieldViewModel(field: field)
        vm.textValue = ""
        XCTAssertFalse(vm.validate())
        XCTAssertNotNil(vm.errorMessage)
    }

    func test_validation_requiredTextField_nonEmptyPasses() async {
        let field = makeTextField(required: true)
        let vm = FieldViewModel(field: field)
        vm.textValue = "Summer Sale"
        XCTAssertTrue(vm.validate())
        XCTAssertNil(vm.errorMessage)
    }

    func test_validation_optionalTextField_emptyPasses() async {
        let field = makeTextField(required: false)
        let vm = FieldViewModel(field: field)
        vm.textValue = ""
        XCTAssertTrue(vm.validate())
        XCTAssertNil(vm.errorMessage)
    }

    func test_validation_regexMatch_passes() async {
        let field = makeTextField(required: true, regex: "^[0-9]+$")
        let vm = FieldViewModel(field: field)
        vm.textValue = "42"
        XCTAssertTrue(vm.validate())
        XCTAssertNil(vm.errorMessage)
    }

    func test_validation_regexMismatch_fails() async {
        let field = makeTextField(required: true, regex: "^[0-9]+$")
        let vm = FieldViewModel(field: field)
        vm.textValue = "not-a-number"
        XCTAssertFalse(vm.validate())
        XCTAssertNotNil(vm.errorMessage)
    }

    func test_validation_invalidRegexPattern_doesNotCrash() async {
        let field = makeTextField(required: false, regex: "[[[invalid")
        let vm = FieldViewModel(field: field)
        vm.textValue = "anything"
        XCTAssertNoThrow(vm.validate())
        // Invalid pattern treated as no pattern — should pass
        XCTAssertTrue(vm.validate())
    }

    func test_validation_checkbox_requiredUncheckedFails() async {
        let field = makeCheckboxField(required: true)
        let vm = FieldViewModel(field: field)
        vm.boolValue = false
        XCTAssertFalse(vm.validate())
    }

    func test_validation_checkbox_requiredCheckedPasses() async {
        let field = makeCheckboxField(required: true)
        let vm = FieldViewModel(field: field)
        vm.boolValue = true
        XCTAssertTrue(vm.validate())
    }

    func test_validation_whitespaceOnly_treatedAsEmpty() async {
        let field = makeTextField(required: true)
        let vm = FieldViewModel(field: field)
        vm.textValue = "   \t  "
        XCTAssertFalse(vm.validate())
    }

    // MARK: - All-in-one payload edge cases

    func test_colorPickerType_filteredAsUnknown() async throws {
        let schema = try allInOneSchema
        let ids = schema.sortedFields.map(\.id)
        XCTAssertFalse(ids.contains("brand_color"), "COLOR_PICKER field must be filtered out")
    }

    func test_bundlePayload_fieldsSortedCorrectly() async throws {
        let schema = try allInOneSchema
        let orders = schema.sortedFields.map(\.order)
        XCTAssertEqual(orders, orders.sorted(), "sortedFields must be in ascending order")
    }

    func test_bundlePayload_firstFieldIsCampaignName() async throws {
        // campaign_name has order:1 despite being 3rd in the JSON array
        let schema = try allInOneSchema
        XCTAssertEqual(schema.sortedFields.first?.id, "campaign_name")
    }

    func test_bundlePayload_lastFieldIsAcceptLegal() async throws {
        // accept_legal has order:10 — must be last
        let schema = try allInOneSchema
        XCTAssertEqual(schema.sortedFields.last?.id, "accept_legal")
    }

    func test_defaultTextValue_truncatedToMaxLength() async throws {
        // Inline field JSON — does not depend on form.json being in the test bundle.
        // default_value is 48 chars, max_length is 20 — FieldViewModel must truncate to 20.
        let json = """
        {
          "id": "campaign_name",
          "order": 1,
          "type": "TEXT",
          "subtype": "PLAIN",
          "label": "Campaign Name",
          "default_value": "Summer Sale 2026 - Extended Promotional Edition",
          "max_length": 20,
          "error_message": "Name is required and cannot exceed 20 characters.",
          "required": true
        }
        """
        let field = try JSONDecoder().decode(FormField.self, from: Data(json.utf8))
        let vm = FieldViewModel(field: field)
        XCTAssertFalse(vm.textValue.isEmpty, "Default value should be pre-populated")
        XCTAssertLessThanOrEqual(vm.textValue.count, 20, "textValue must be truncated to max_length")
        XCTAssertEqual(vm.textValue, "Summer Sale 2026 - E")
    }

    func test_toggleDefaultValue_true_prePopulated() async throws {
        // Inline field JSON — does not depend on form.json being in the test bundle.
        let json = """
        {
          "id": "enable_ai_opt",
          "order": 8,
          "type": "TOGGLE",
          "label": "Enable AI Bidding Optimization",
          "default_value": true,
          "required": false
        }
        """
        let field = try JSONDecoder().decode(FormField.self, from: Data(json.utf8))
        let vm = FieldViewModel(field: field)
        XCTAssertTrue(vm.boolValue, "Toggle default_value:true must pre-populate boolValue")
    }

    func test_emptyOptionsDropdown_doesNotCrash() async throws {
        let schema = try allInOneSchema
        let field = try XCTUnwrap(schema.sortedFields.first(where: { $0.id == "billing_account" }))
        XCTAssertNotNil(field.options)
        XCTAssertEqual(field.options?.count, 0)
        let vm = FieldViewModel(field: field)
        XCTAssertFalse(vm.validate())
    }

    func test_checkboxMetadata_twoLinks() async throws {
        let schema = try allInOneSchema
        let field = try XCTUnwrap(schema.sortedFields.first(where: { $0.id == "accept_legal" }))
        XCTAssertEqual(field.metadata?.count, 2)
        XCTAssertNotNil(field.metadata?["Terms of Service"])
        XCTAssertNotNil(field.metadata?["Privacy Policy"])
    }

    func test_darkTheme_decodesCorrectly() async throws {
        let schema = try allInOneSchema
        XCTAssertEqual(schema.theme.backgroundColor, "#121212")
        XCTAssertEqual(schema.theme.textColor, "#E0E0E0")
        XCTAssertEqual(schema.theme.borderColor, "#333333")
        XCTAssertEqual(schema.theme.errorColor, "#CF6679")
    }

    // MARK: - Full payload decoded inline

    func test_bundleJSON_loadsAndDecodesWithoutError() async throws {
        let schema = try allInOneSchema
        XCTAssertFalse(schema.formTitle.isEmpty)
        XCTAssertFalse(schema.sortedFields.isEmpty)
    }

    // MARK: - Factory helpers

    private func makeTextField(
        required: Bool,
        regex: String? = nil,
        subtype: FieldSubtype = .plain
    ) -> FormField {
        let json = """
        {
          "id": "test_field",
          "order": 1,
          "type": "TEXT",
          "subtype": "\(subtype.rawValue)",
          "label": "Test",
          "required": \(required ? "true" : "false")
          \(regex.map { ", \"regex\": \"\($0)\"" } ?? "")
        }
        """
        return try! JSONDecoder().decode(FormField.self, from: Data(json.utf8))
    }

    private func makeCheckboxField(required: Bool) -> FormField {
        let json = """
        {
          "id": "check_field",
          "order": 1,
          "type": "CHECKBOX",
          "label": "Accept",
          "required": \(required ? "true" : "false")
        }
        """
        return try! JSONDecoder().decode(FormField.self, from: Data(json.utf8))
    }
}
