# Eulerity iOS Take-Home Exercise
### Dynamic Form Builder - Server-Driven UI

---

## Overview

A single-screen iOS application that renders a fully dynamic form from a local JSON payload. Every layout decision - field order, field type, theming, validation rules, and rich text - is driven entirely by the JSON. The app contains no hardcoded form structure.

---

## Architecture

### Pattern: Pragmatic MVVM

The project follows a clean MVVM architecture with a dedicated Services layer. This was a deliberate choice over alternatives:

- **MVC** was ruled out because SwiftUI's declarative `View` already subsumes the controller role, forcing MVC produces Massive View logic with no separation benefit.
- **VIPER / Clean Architecture** was ruled out as over-engineering for a single-screen, offline application with one data source. A five-layer architecture would introduce boilerplate that obscures rather than demonstrates ability.
- **MVVM** is the natural fit: SwiftUI was designed around it, ViewModels are plain testable classes, and it matches Eulerity's stated iOS stack.

### Layer Map

```
Eulerity Ios Take Home Exercise/
|
+-- App/
|   +-- Eulerity_Ios_Take_Home_ExerciseApp.swift   # Entry point
|
+-- Models/                                         # Pure Decodable structs
|   +-- FormSchema.swift                            # Root JSON model + sortedFields
|   +-- Theme.swift                                 # Hex to SwiftUI Color
|   +-- FormField.swift                             # Field descriptor + FieldType enum
|   +-- FieldOption.swift                           # Dropdown option
|
+-- ViewModels/
|   +-- FormViewModel.swift                         # Loads schema, owns FieldViewModels,
|   |                                               # drives validation + submission
|   +-- FieldViewModel.swift                        # Per-field live state + validation logic
|
+-- Views/
|   +-- FormView.swift                              # Root screen, FocusState owner
|   +-- Fields/
|   |   +-- TextFieldView.swift                     # PLAIN, NUMBER, URI, SECURE subtypes
|   |   +-- MultilineFieldView.swift                # MULTILINE subtype
|   |   +-- DropdownFieldView.swift                 # Single + multi-select
|   |   +-- ToggleFieldView.swift                   # TOGGLE
|   |   +-- CheckboxFieldView.swift                 # CHECKBOX + AttributedString links
|   +-- Components/
|       +-- ThemedButton.swift                      # Themed Save button
|
+-- Services/
|   +-- JSONLoader.swift                            # Protocol-backed bundle loader
|
+-- Resources/
    +-- form.json                                   # All-in-one test payload
```

### Data Flow

```
form.json (bundle)
    --> JSONLoader.load()
            --> FormSchema (Decodable)
                    --> FormViewModel.init()
                            --> [FieldViewModel] (one per sorted field)
                                    --> FormView -> field dispatch -> Field Views
```

---

## Key Product Decisions

### 1. `order` drives rendering, not array index
`FormSchema.sortedFields` sorts and filters before the ViewModel ever sees the fields. The JSON payload deliberately scrambles field order (e.g. `campaign_name` is 3rd in the array but has `order: 1`) - this is handled transparently.

### 2. Unknown field types are silently ignored
`FieldType` uses a custom `init(from:)` that maps unrecognised strings to `.unknown`. `sortedFields` filters these out. The all-in-one payload includes `COLOR_PICKER` specifically to exercise this path - the app never crashes.

### 3. `default_value` supports both String and Bool
The JSON spec uses a singular `"default_value"` key for both TEXT fields (string) and TOGGLE fields (boolean). Since Swift's `Codable` cannot decode one key into two typed properties simultaneously via synthesis, the model uses two optional properties (`defaultTextValue`, `defaultBoolValue`) decoded with `try?` - whichever type matches wins, the other is nil.

### 4. `FormField` is `Decodable`, not `Codable`
Auto-synthesis of `Encodable` would fail when two stored properties share one `CodingKey`. Since the model is read-only (JSON in, never out), `Decodable` is the correct and sufficient conformance.

### 5. FocusState lives in one place
All `@FocusState` logic and the keyboard toolbar are owned exclusively by `FormView`. Field views receive a `FocusState<String?>.Binding` and only manage `.focused()` - they have no toolbar of their own. This prevents the toolbar multiplication bug (N fields x 1 toolbar each = N simultaneous toolbar buttons) and ensures the Next/Done button is always computed from the single source of truth.

### 6. Validation is non-short-circuiting
`FormViewModel.submitTapped()` uses `.map { $0.validate() }.allSatisfy { $0 }` rather than `.allSatisfy { $0.validate() }`. This ensures every field's error message is surfaced simultaneously on first Save tap, not one at a time.

### 7. JSONLoader is protocol-backed
`JSONLoader` conforms to `JSONLoading`. `FormViewModel` accepts any `JSONLoading` in its initialiser, enabling clean mock injection in unit tests without any third-party dependency injection framework.

### 8. Zero third-party dependencies
No SPM packages. Pure Swift + SwiftUI + Foundation. Fully auditable, no supply chain risk, no version conflicts.

---

## Features Implemented

### Must-Have
| Feature | Implementation |
|---|---|
| TEXT - PLAIN, NUMBER, URI, SECURE, MULTILINE | `TextFieldView`, `MultilineFieldView` with per-subtype keyboard type, autocapitalisation, autocorrect |
| DROPDOWN single + multi-select | `DropdownFieldView` - Menu picker / checkmark row list |
| TOGGLE | `ToggleFieldView` with theme tint |
| CHECKBOX | `CheckboxFieldView` |
| Field order from `order` key | `FormSchema.sortedFields` |
| Global theme (hex colors) | `Theme.swift` + `Color(hex:)` extension |
| Required field validation with inline errors | `FieldViewModel.validate()` |
| Save - key-value pairs to Xcode console + alert | `FormViewModel.submitTapped()` |
| Unknown type - silent ignore, no crash | `FieldType.unknown` + filter |
| Fully offline, bundle JSON | `JSONLoader` via `Bundle.main` |
| `default_values` pre-population (DROPDOWN) | `FieldViewModel.init` |
| `max_length` real-time enforcement | `.onChange` in field views |

### Optional Enhancements
| Feature | Implementation |
|---|---|
| Rich text Checkbox with tappable URLs | `AttributedString` with `.link` attribute, `OpenURLAction` to Safari |
| `clickable_text_color` per-field override | Applied to `AttributedString` link foreground |
| Regex validation on TEXT fields | `NSRegularExpression` in `FieldViewModel.validateText()` |
| Focus management - Next / Done keyboard toolbar | Single `@FocusState` + one `.toolbar` in `FormView` |
| Unit tests (XCTest) | `FormParserTests.swift` - 26 tests covering decode, ordering, edge cases, validation |

---

## Test Payload

`form.json` uses the all-in-one stress payload covering every field type and edge case:

| Rendered order | Field ID | Type | Edge case |
|---|---|---|---|
| 1 | `campaign_name` | TEXT/PLAIN | `default_value` truncated by `max_length: 20` |
| 2 | `daily_budget` | TEXT/NUMBER | Decimal keyboard |
| 3 | `destination_url` | TEXT/URI | URL keyboard, no autocorrect |
| 4 | `ad_networks` | DROPDOWN multi | 3 options, required |
| 5 | `billing_account` | DROPDOWN | Empty `options: []` |
| n/a | `brand_color` | COLOR_PICKER | Unknown type, silently filtered |
| 6 | `enable_ai_opt` | TOGGLE | `default_value: true` pre-populates toggle |
| 7 | `admin_password` | TEXT/SECURE | SecureField |
| 8 | `accept_legal` | CHECKBOX | Two tappable links in label |

Fields are intentionally scrambled in the JSON array to prove `order`-based sorting.

---

## Requirements

- Xcode 15+
- iOS 16.0 deployment target
- Swift 5.9+
- No external dependencies

## Running the Project

1. Open `Eulerity Ios Take Home Exercise.xcodeproj`
2. Select a simulator (iPhone 15 or later recommended)
3. Build and run (`Cmd+R`)
4. Tap **Save** to trigger validation; fill all required fields to see the submission console output

## Running Tests

1. Add a Unit Test target in Xcode: **File > New > Target > Unit Testing Bundle**
2. Add `FormParserTests.swift` to the test target
3. Set the host application to `Eulerity Ios Take Home Exercise`
4. Run tests with `Cmd+U`
