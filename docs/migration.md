# Blizzard templates → LibMrMythicalUI

Common Retail UI patterns and the Lib method that replaces them for Mythical product chrome.

| Blizzard / hand-rolled | LibMrMythicalUI | Notes |
| --- | --- | --- |
| `CreateFrame(..., "BackdropTemplate")` + backdrop | `CreatePanel` | SVG panel chrome + title |
| `UIPanelButtonTemplate` / `UISpecialFrames` chrome | `CreateButton`, `CreateCloseButton` | `SetText`/`GetText` aliases on buttons |
| `UICheckButtonTemplate` | `CreateCheckbox` | `SetEnabled` / `Enable` / `Disable` |
| `UIPanelScrollFrameTemplate` | `CreateScrollFrame` | Custom scrollbar; `UpdateScrollChildRect` alias |
| `UIDropDownMenuTemplate` + `UIDropDownMenu_*` | `CreateDropdown` | `{ text, value }` items; pooled menu rows |
| `InputBoxTemplate` | `CreateEditBox` | Single-line + placeholder |
| Multi-line notes / paste | `CreateMultiLineEditBox` | ScrollFrame + EditBox |
| `OptionsSliderTemplate` | `CreateSlider` | Theme track/thumb |
| StatusBar + textures | `CreateStatusBar` | `SetMinMaxValues` / `SetValue` aliases |
| `GameMenuFrame`-style confirm | `CreateConfirmDialog` | Escape cancels; branded panel |
| Color swatch + `ColorPickerFrame` | `CreateColorPicker` | Theme border; `SetupColorPickerAndShow` |
| Manual `SetPoint` chains | `PlaceBelow` / `PlaceRight` / `CreateStack` | Tiny helpers only |
| Hand-rolled drag + SavedVariables | `RegisterMovable` | Corner-aware persistence |
| Dense icon + text + action rows | `CreateDataRow` / `CreateListRow` | Multi-column vs simple list |
| Live recolor after skin change | `RefreshTheme(root?)` | After `SetThemeColor` / `ApplyProfile` |

See [patterns.md](patterns.md) for copy-paste recipes (nav shell, dropdown migration, settings form).

## AceConfig vs LibMrMythicalUI

| Use | When |
| --- | --- |
| **AceConfig / AceGUI** | Full options panels from option tables, Blizzard settings integration, shared Ace ecosystem widgets |
| **LibMrMythicalUI** | Product chrome — main windows, advisors, loot/gear desks, themed SVG panels that match Mythical branding |

LibMrMythicalUI is **not** an AceConfig replacement: no option-table generator, TreeGroup, or LSM/Masque deep integration. Prefer Ace for deep settings UIs; prefer this lib for the surfaces players live in day-to-day.

## Embed sync

After bumping the canonical `LibMrMythicalUI/` tree, run `scripts/sync-lib-embeds.ps1` (or `.sh`) so all product embeds pick up the new LibStub minor. Details: [embedding.md](embedding.md#updating).
