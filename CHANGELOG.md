## 1.0.0

* First stable release of `flutter_ui_forms` — zero-dependency Flutter form UI kit built on `flutter/widgets.dart` and `flutter/services.dart`.
* Complete core widget suite: `UIText`, `UITextField`, `UIDropdown<T>`, `UIMultiDropdown<T>`, `UICheckbox`, `UICheckboxGroup<T>`, `UIRadio`, `UIRadioGroup<T>`, `UISwitch`, `UIButton`, `UIButtonRow`, and `UIFieldLabel`.
* Token-based theming (`UIScope`, `UIThemeConfig`), model-to-server mapping (`UIItemAdapter<T, V>`), and centralized form state/freezing (`UIForm`, `UIFormController`).
* Aligned `README.md` license reference with BSD-3-Clause, cleaned up introductory wording, and verified showcase media rendering.

---
## 0.0.5

* Refactored `UITextField` (33 KB → 17 KB) by extracting UITextFieldStyleSpec, UITextFieldEyeIcon, UITextFieldTrailingSlot and UITextFieldFrame. 
* Updated hardware `Backspace` handling in `UITextField` to invoke 'onChanged' and debounced callbacks consistently. 
* Slimmed `UIDropdown` (23 KB → 17 KB) and `UIMultiDropdown` (27 KB → 21 KB) around UIDropdownChevron, UIDropdownPresetStyle, UIDropdownFieldFrame and UIDropdownMenuShell with UIFormController lifecycle integration. 
* Excluded build artifacts, generated docs, and IDE files from the published archive (compressed size - 158 KB → 57 KB).

---
## 0.0.4

* Compressed GIFs are added for better and smooth views

---
## 0.0.3

* Added missing library-level API documentation
* Added GIFs to readme file to make library more readable

---
## 0.0.2

* Removed `package:flutter/material.dart` from `lib/src/theme/ui_kit_theme.dart` and updated `isCupertino` to resolve platform state via `defaultTargetPlatform`, keeping `lib/` strictly on `package:flutter/widgets.dart` and `package:flutter/services.dart`.
* Added `///` dartdoc comments across exported library, theme, form/adapter utility, and widget APIs to raise public API documentation coverage above the `pub.dev` 20% threshold.
* Tightened `description` in `pubspec.yaml` to fit the 60-180 character range and added `topics` metadata (`flutter`, `forms`, `ui-components`, `widgets`, `design-system`).
* Adjusted `analysis_options.yaml` lint configuration so static analysis passes without `public_member_api_docs` info noise.

---
## 0.0.1

* **Initial Preview Release**
* **Theming Core (`UIScope`, `UIKitTheme`, `UIThemeConfig`, `UIPlatformMode`):**
    * Inherited subtree token propagation without requiring `MaterialApp` or `CupertinoApp`.
    * Built-in presets (`.outlined()`, `.filled()`, `.underlined()`, `.minimal()`, `.flowing()`) and adaptive/platform overrides.
* **Typography (`UIText`):**
    * Semantic variants (`display`, `title`, `body`, `caption`), inline substring highlights (`UITextHighlight`), and expandable `Show more` / `Show less` toggles with configurable alignment.
* **Text Input (`UITextField`):**
    * Full `TextEditingController`, `FocusNode`, `TextInputFormatter`, and keyboard action support.
    * Built-in clear button, password obscure toggle (eye icon or text), flowing labels, and idle/focused/error/disabled states.
* **Dropdowns (`UIDropdown<T>`, `UIMultiDropdown<T>`):**
    * Overlay-anchored single and multi-select dropdowns with client/custom search filtering, Select All, custom selected-value builders, and keyboard/outside-tap dismissal.
* **Selection Controls (`UICheckbox`, `UICheckboxGroup<T>`, `UIRadio<T>`, `UIRadioGroup<T>`, `UISwitch`):**
    * Custom-painted indicators built strictly on `flutter/widgets.dart` and `flutter/services.dart`.
    * Standardized top-level `UIFieldLabel` headers with required indicators (`*`), `vertical`/`horizontal`/`wrap` group layouts, Select All / Clear All actions, tristate checkbox support, and `fullWidth` switch rows.
* **Actions (`UIButton`, `UIButtonRow`):**
    * `filled`, `outlined`, `text`, and `ghost` variants with `small`/`medium`/`large` sizes, async loading spinner + `loadingText`, leading/trailing builders, and equal-width button rows.
* **Data Mapping & Form State (`UIItemAdapter<T, V>`, `UIForm`, `UIFormController`):**
    * Decouples API domain models (`T`) from display labels and server payloads (`V`).
    * Centralized form freezing (`isFrozen`), async submit guarding (`runSubmit`), and per-field or form-level validation errors.