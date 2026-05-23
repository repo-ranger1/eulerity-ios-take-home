# AI Collaboration Log

**Tool:** Claude (claude-sonnet-4-6) via Claude Code CLI
**Project:** Eulerity iOS Take-Home Exercise - Dynamic Form Builder
**Developer:** Gautam

---

## How AI Was Used

Claude Code was used as a primary development partner throughout this project, not as a code generator to copy from, but as a collaborative system to reason through architecture decisions, implement layered code, catch bugs, and iterate on edge cases. Every output was reviewed, understood, and validated before being accepted.

The workflow followed a deliberate prompt strategy: high-context, constraint-first instructions that gave the model enough domain specificity to produce production-quality output on the first pass, with targeted follow-up for refinement.

---

## Session Log

---

### 1. Project Briefing and Spec Analysis

**My prompt (paraphrased):**
> I am building a Dynamic Form Builder iOS app as a take-home exercise. The core constraint is that the entire UI must be driven by a local JSON payload with no hardcoded form structure. The app must be fully offline. The JSON contains a theme block with hex color values, a form title, and a fields array. Each field has an id, order integer, type, optional subtype, label, placeholder, max_length, required flag, error_message, and type-specific properties. Field types are TEXT (subtypes: PLAIN, MULTILINE, NUMBER, URI, SECURE), DROPDOWN (single and multi-select via allow_multiple), TOGGLE, and CHECKBOX. Fields must render in order integer order, not array index order. On Save, all required fields must validate simultaneously and show inline errors. A valid submission prints key-value pairs to the Xcode console and shows a confirmation alert. Unknown field types must be silently ignored without crashing. Do not make any changes yet - analyse everything first and confirm understanding.

**What the AI did:**
- Produced a structured breakdown of all field types, subtypes, theming requirements, validation rules, ordering logic, and submission behaviour
- Confirmed iOS 16.0 as the minimum deployment target
- Identified the key defensive parsing requirements: unknown types to `.unknown`, missing optional fields handled via `decodeIfPresent`, `order` sorting decoupled from array position

**What I took from it:**
This shared understanding was established before any code was written. It became the reference point for every subsequent implementation decision.

---

### 2. Company Research and Architecture Decision

**My prompt (paraphrased):**
> Before we start implementation, research Eulerity as a company. Find their engineering stack, iOS patterns, job postings, anything publicly available. Then analyse MVC, MVVM, MVVM-C, VIPER, Clean Architecture, and TCA against this specific project. Evaluate each on SwiftUI fit, testability, project size, and what senior iOS engineers at large firms actually use. Give me a concrete recommendation with full reasoning - not just a trade-off list. Also consider what would read well to an experienced iOS reviewer at this company specifically.

**What the AI did:**
- Researched Eulerity via web: found job postings explicitly citing Swift, SwiftUI, UIKit, MVVM/MVC, Firebase, CocoaPods, SPM, and an AI-native engineering culture (Claude Code and GitHub Copilot listed as required daily tools)
- Confirmed iOS 16.0 deployment target from their postings
- Evaluated all six patterns against the project:
  - MVC ruled out: SwiftUI's `View` already subsumes the controller role, producing Massive View logic
  - VIPER/Clean ruled out: single-screen offline app with one data source has no navigation stack, interactors, or use cases to justify five layers; senior reviewers would flag it as over-engineering
  - TCA ruled out: adds a heavy SPM dependency to a zero-network, zero-package project; risk that reviewers are unfamiliar with the framework
  - MVVM-C ruled out: coordinator pattern adds value for multi-screen navigation, not applicable here
  - Recommended **Pragmatic MVVM**: direct match to Eulerity's stated stack, natural fit for SwiftUI's `ObservableObject` and `@Published`, ViewModels are plain testable classes, right-sized for the scope

**My decision:** Approved MVVM with a protocol-backed Services layer. Proceeded to structure.

---

### 3. Project Structure and Architecture Scaffolding

**My prompt (paraphrased):**
> Implement the full directory and file structure for this architecture. Leave all files as documented stubs only - no implementation yet. Each file must have a single-line comment stating its responsibility precisely so intent is clear before code is written. Structure should cleanly separate Models, ViewModels, Views (with Fields and Components subdirectories), Services, and Resources.

**What the AI did:**
- Created `App/`, `Models/`, `ViewModels/`, `Views/Fields/`, `Views/Components/`, `Services/`, `Resources/` directories
- Created 14 stub files each with a responsibility comment
- Placed the initial sample JSON payload into `Resources/form.json`

**My note:** Added all files to the Xcode target manually after creation, as Xcode does not auto-detect files created outside the IDE.

---

### 4. Full Implementation - Models to Services to ViewModels to Views

**My prompt (paraphrased):**
> Implement all layers in strict dependency order: Models first since everything depends on them, then Services, then ViewModels, then Views. Each layer must be complete and correct before moving to the next. Apply defensive Codable parsing throughout - unknown types must never crash, all optional fields must have safe fallbacks. The Services layer must be protocol-backed for testability. ViewModels must be ObservableObject. Validation must be non-short-circuiting - all fields validate on Save simultaneously, not one at a time.

**Implemented in order:**

**Models:**
- `FieldOption` - `Decodable + Identifiable + Hashable`
- `Theme` - hex string decoding with a `Color(hex:)` extension on SwiftUI Color
- `FormField` - `FieldType` and `FieldSubtype` enums with `.unknown` fallback via custom `init(from:)`; all optional fields use `decodeIfPresent`
- `FormSchema` - `sortedFields` computed property that filters `.unknown` types and sorts by `order` integer

**Services:**
- `JSONLoading` protocol enabling mock injection in tests
- `JSONLoader` - resolves JSON file from `Bundle.main`, throws typed `JSONLoaderError`

**ViewModels:**
- `FieldViewModel` - owns text/bool/selectedOptionIDs state per field; `validate()` returns Bool and sets `errorMessage`; `exportValue` produces the submission string
- `FormViewModel` - loads schema via injected `JSONLoading`, creates `[FieldViewModel]` from `sortedFields`, drives validation with `.map { $0.validate() }.allSatisfy { $0 }`, handles alert state and Xcode console output

**Views:**
- `FormView` - root dispatcher, `@FocusState` owner, single keyboard toolbar
- `TextFieldView` - PLAIN, NUMBER, URI, SECURE with correct keyboard types, autocapitalisation, autocorrect settings
- `MultilineFieldView` - MULTILINE with TextEditor
- `DropdownFieldView` - Menu picker for single-select, checkmark rows for multi-select
- `ToggleFieldView` - SwiftUI Toggle with theme tint
- `CheckboxFieldView` - checkbox with `AttributedString` rich label and tappable Safari links
- `ThemedButton`, `ThemedTextFieldStyle`

---

### 5. Optional Enhancements

**My prompt (paraphrased):**
> Implement all three optional enhancements. Regex validation on TEXT fields - parse it from JSON, enforce it in validation, handle invalid patterns without crashing. FocusState keyboard management - Next and Done buttons that chain through text fields in rendered order. XCTest unit tests for the parser - cover all field types, edge cases, validation logic, and the full bundle JSON. All three should be production quality, not demo code.

**Regex validation:**
- `regex: String?` added to `FormField`
- `FieldViewModel.validateText()` runs `NSRegularExpression`; invalid patterns treated as no-op
- `daily_budget` field in `form.json` updated with `"regex": "^[0-9]+(\\.[0-9]{1,2})?$"`

**Focus management:**
- `@FocusState<String?> var focusedFieldID` owned exclusively by `FormView`
- `FocusState<String?>.Binding` passed down to each text field view
- `nextFocusableID(after:)` computes the next text field ID by sorted order
- Single `.toolbar` on the `ScrollView` reads `focusedFieldID` and renders one Next or Done button

**Unit tests (26 tests):**
- Theme decode, `Color(hex:)` valid and invalid cases, field ordering, unknown type filtering, optional field defaults, `default_values` pre-population, regex parsing, full validation matrix (required, optional, regex match, regex mismatch, whitespace, checkbox), bundle JSON end-to-end

---

### 6. All-in-One Test Payload Integration

**My prompt (paraphrased):**
> I have added a comprehensive all-in-one stress test JSON to Resources/form.json. This payload is designed to exercise every field type and edge case simultaneously. Analyse whether our current implementation can handle this payload correctly as-is. Report any pain points or gaps where the new JSON would break or behave unexpectedly, then I will give you direction on how to address them.

**AI analysis - pain points identified:**

1. `"default_value": "string"` on TEXT fields: the existing model only had `default_values` as a `[String]` array for DROPDOWN. A singular string default on a TEXT field would be silently dropped.
2. `"default_value": true` on TOGGLE fields: same `default_value` key, boolean type. No mechanism to pre-populate toggle state existed.
3. Empty `"options": []` on a DROPDOWN: handled without crash already, but validation correctly fails since required with no selection.
4. `COLOR_PICKER` type: decoded to `.unknown` and filtered - already handled correctly.
5. `campaign_name` `default_value` string is longer than its `max_length: 20` - needed truncation on pre-population, not just on user input.

**My direction (paraphrased):**
> For the default_value issue: add two separate optional properties to FormField - one typed String for TEXT and one typed Bool for TOGGLE, both mapping to the same default_value CodingKey, decoded defensively with try? so whichever type matches wins. Apply the correct one in FieldViewModel.init based on field type. For the TEXT default, respect max_length truncation at init time. The empty options dropdown and COLOR_PICKER are already handled - leave those alone.

**What was implemented:**
- `defaultTextValue: String?` and `defaultBoolValue: Bool?` added to `FormField`, both decoded from `"default_value"` via `try?`
- `FieldViewModel.init` updated to apply correct default by field type, with `max_length` truncation for TEXT
- `FormField` and `FormSchema` changed from `Codable` to `Decodable` - Swift cannot synthesise `encode(to:)` when two stored properties share one `CodingKey`, and these models are read-only so `Encodable` is unnecessary
- `form.json` replaced with the full all-in-one payload (9 fields, intentionally scrambled array order, dark theme)
- 8 new unit tests added covering all new edge cases

---

### 7. Bug Fix - Keyboard Toolbar Duplication

**My prompt (paraphrased):**
> There is a bug with the keyboard toolbar. I am seeing four buttons above the keyboard simultaneously - three labelled Next and one labelled Done. Done works correctly and dismisses the field. Of the three Next buttons, two skip fields and one moves focus backwards. Investigate the root cause - I want the architectural diagnosis, not a surface patch. Then fix it properly.

**AI diagnosis:**

The bug was architectural. Each `TextFieldView` and `MultilineFieldView` registered its own `.toolbar { ToolbarItemGroup(placement: .keyboard) }`. SwiftUI renders all keyboard toolbar item groups from every view currently in the hierarchy at once, not just the focused one. With four text fields in the view tree, four separate toolbar groups were active simultaneously. Each had a hardcoded `nextFieldID` computed at init time from its position in the array, which became stale and incorrect once the focused field changed. The result was four buttons on one bar, pointing to four different and wrong targets.

**Fix:**
- Removed `.toolbar` and `nextFieldID` entirely from `TextFieldView` and `MultilineFieldView`
- Field views now only declare `.focused(focusBinding, equals: vm.field.id)` - no toolbar responsibility
- A single `.toolbar` on the `ScrollView` in `FormView` reads `focusedFieldID` at render time, calls `nextFocusableID(after:)` dynamically, and renders exactly one button - Next or Done - always computed from the live focused field

One toolbar. One source of truth. Always correct.

---

## Reflection

**What worked well with AI collaboration:**

- **Architecture research grounded in real context.** Rather than a generic MVVM-vs-VIPER comparison, the model researched Eulerity's actual job postings and mapped the recommendation to their stated stack. That produced a defensible decision backed by evidence, not opinion.
- **Layer-by-layer implementation with explicit ordering.** Specifying Models before Services before ViewModels before Views produced clean, compilable code at each stage with no circular dependencies introduced.
- **Systematic feature auditing before moving to enhancements.** Asking the AI to audit its own output against the spec before proceeding to optional enhancements confirmed completeness and gave confidence to move forward.
- **Compatibility analysis before integration.** Providing the new JSON payload and asking for a gap analysis before touching any code produced a clear, prioritised list of issues rather than discovering them as runtime crashes.

**Where I pushed back and iterated:**

- The initial focus management design distributed toolbar responsibility into each field view. I identified this as architecturally incorrect before it was even reported as a bug - any stateful UI owned by a multi-instance view is a liability - and directed the AI to redesign it with a single owner in FormView.
- The `Codable` vs `Decodable` compiler error was reported with the exact error message. The AI correctly traced it to two stored properties sharing one `CodingKey` blocking `Encodable` synthesis and applied the minimal correct fix.
- The `default_value` handling required explicit direction on the implementation strategy. The AI identified the gap but the approach - two typed optional properties decoded defensively from one key - was specified as part of the prompt.

**What I would have done differently:**

- The distinction between `default_value` (singular, string or bool) and `default_values` (array, DROPDOWN) should have been called out during the initial spec analysis. Catching it there would have avoided a retroactive model change mid-project.

---

*AI tool used: Claude Code (claude-sonnet-4-6) - Anthropic*
