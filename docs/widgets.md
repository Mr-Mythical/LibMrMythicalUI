# Widget & helper API

All factories are methods on `LibStub("LibMrMythicalUI-1.0")`. Unless noted, `opts` is optional.

Coordinates use WoW **TOPLEFT** offsets (`y` is typically negative downward). Prefer `Lib:ApplyRect(region, { x, y, w, h })` for consumer-owned layout tables.

---

## Chrome & structure

### `CreatePanel(parent, opts)`

Floating dialog / main window with SVG panel background.

| Option | Type | Notes |
| --- | --- | --- |
| `name` | string | Global frame name |
| `title` | string | Title fontstring |
| `width`, `height` | number | Defaults from `Theme.FRAME` |
| `movable` | boolean | Drag to move |
| `frameStrata` | string | Default `"DIALOG"` |

Methods: `SetTitle`, `GetTitle`.

### `CreateSection(parent, opts)`

Titled block with divider and `.Content` child for nesting.

| Option | Notes |
| --- | --- |
| `title`, `width`, `height`, `name` | |

Methods: `SetTitle`, `GetContent`.

### `CreateScrollFrame(parent, opts)`

Custom scrollbar (no `UIPanelScrollFrameTemplate`).

| Option | Notes |
| --- | --- |
| `width`, `height`, `name` | |

Methods: `SetScrollChild(child)`, `GetScrollChild`, `SetVerticalScroll(offset)`.

Enable mouse wheel over the frame; child height should exceed the view for scrolling.

### `CreateTabGroup(parent, opts)`

Horizontal nav tabs + page frames.

```lua
local tabs = Lib:CreateTabGroup(parent, {
  width = 400,
  height = 200,
  tabs = {
    { text = "General", key = "general" },
    { text = "Advanced", key = "advanced" },
  },
  selected = "general",
  onSelect = function(key) end,
})
-- tabs._tabs[i].Page  — per-tab content frame
tabs:SetSelected("advanced")
tabs:GetContent()  -- shared content host
```

### `CreateDivider(parent, opts)`

Horizontal rule. `opts`: `width`, `height`.

### `CreateHeader(parent, opts)` / `CreateLabel(parent, opts)`

| | Header | Label |
| --- | --- | --- |
| Default font | Large / accent color | Normal / `opts.color` theme key |
| Options | `text`, `width`, `font` | `text`, `width`, `height`, `color`, `font`, `justifyH` |

Both expose `SetText`. Label also has `SetTextColorKey(key)`.

---

## Actions

### `CreateButton(parent, opts)`

| Option | Notes |
| --- | --- |
| `text`, `width`, `height`, `name` | |
| `onClick` | function |
| `variant` | `"normal"` / `"active"` |
| `icon` | asset key for left icon |

Methods: `SetLabel`, `GetLabel`, `SetVariant`, `SetEnabledState`, `SetActive`.

### `CreateNavTab(parent, opts)`

Sidebar / filter tab. Options: `text`, `width`, `height`, `id`, `selected`, `onClick`, `name`.

Methods: `SetLabel`, `SetSelected`, `IsSelected`.

### `CreateCloseButton(parent, onClick)`

SVG close control. Position with `SetPoint` (often `TOPRIGHT`).

### `CreateCheckbox(parent, opts)`

`text`, `checked`, `onClick(self, checked)`, `width`, `name`.

Methods: `SetLabel`, `SetChecked`, `GetChecked`.

### `CreateEditBox(parent, opts)`

| Option | Notes |
| --- | --- |
| `text`, `placeholder`, `width`, `height`, `name` | |
| `numeric` | boolean |
| `onChange` | `function(frame, text)` on user input |

Methods: `SetText`, `GetText`, `SetPlaceholder`.

Do not call `AttachTooltip` in a way that enables mouse on a parent that blocks the EditBox — prefer `CreateTip` beside the field, or rely on current AttachTooltip (hooks the nested EditBox).

### `CreateMultiLineEditBox(parent, opts)`

ScrollFrame + multi-line EditBox for notes / paste.

| Option | Notes |
| --- | --- |
| `text`, `width`, `height`, `name` | |
| `maxLetters` | optional cap |
| `onChange` | `function(frame, text)` on user input |

Methods: `SetText`, `GetText`, `SetMaxLetters`, `SetFocus`, `ClearFocus`.

### `CreateSlider(parent, opts)`

| Option | Notes |
| --- | --- |
| `width`, `min`, `max`, `step`, `value` | |
| `label`, `lowText`, `highText`, `format` | |
| `onValueChanged` | `function(self, value)` |

Methods: `SetMinMaxValues`, `SetValue`, `GetValue`, `SetValueStep`, `SetLabel`.

### `CreateDropdown(parent, opts)`

Inset field + chevron trigger (not push-button chrome). Custom menu (no `UIDropDownMenuTemplate`).

```lua
Lib:CreateDropdown(parent, {
  width = 160,
  items = {
    { text = "One", value = 1 },
    { text = "Two", value = 2 },
  },
  value = 1,
  onValueChanged = function(self, value) end,
})
```

Methods: `SetItems`, `SetValue`, `GetValue`, `SetWidth`, `ToggleMenu`, `CloseMenu`.

`SetItems` accepts a fresh `{ text, value }` list (rebuilds an open menu). Long menus scroll once content exceeds `maxMenuHeight` (default 280). Menu row buttons are **pooled** across rebuilds (not orphaned).

See [patterns.md](patterns.md) for migrating off `UIDropDownMenuTemplate`.

### `CreateColorPicker(parent, opts)`

Theme-styled swatch that opens Blizzard `ColorPickerFrame`.

```lua
Lib:CreateColorPicker(parent, {
  label = "Accent",
  r = 0.85, g = 0.7, b = 0.25, a = 1,
  hasAlpha = true,
  onChanged = function(self, r, g, b, a) end,
})
```

Methods: `SetColor`, `GetColor`, `SetHasAlpha`, `SetLabel`, `OpenPicker`.

### `CreateConfirmDialog(parent, opts)`

Branded modal panel with title, body, primary/secondary buttons. Escape / backdrop click cancels.

```lua
local dlg = Lib:CreateConfirmDialog(UIParent, {
  title = "Delete profile?",
  message = "This cannot be undone.",
  confirmText = "Delete",
  cancelText = "Cancel",
  onConfirm = function() end,
  onCancel = function() end,
})
dlg:ShowDialog()
```

Methods: `ShowDialog`, `HideDialog`, `Confirm`, `Cancel`, `SetTitle`, `SetMessage`, `SetConfirmText`, `SetCancelText`.

---

## Progress & lists

### `CreateRadialProgress(parent, opts)`

SVG ring + 12.1 radial fill when available.

`size`, `percent` (0–1), `reverse`, `feather`, `showLabel`, `name`, offsets.

Methods: `SetPercent`, `GetPercent`, `SetReverse`, `SetFeather`.

### `CreateStatusBar(parent, opts)`

Linear bar. `width`, `height`, `percent`, `showLabel`, `name`.

Methods: `SetPercent`, `GetPercent`, `SetLabel`.

### `CreateListRow(parent, opts)`

Selectable row. `text`, `secondary`, `width`, `height`, `selected`, `even`, `onClick`, `name`.

Methods: `SetText`, `SetSecondary`, `SetSelected`, `GetSelected`.

### `CreateDataRow(parent, opts)`

Multi-column row for dense lists (gear/loot tables).

```lua
Lib:CreateDataRow(parent, {
  width = 400,
  height = 36,
  even = true,
  selected = false,
  columns = {
    { kind = "icon", size = 28, texture = iconPath },
    { kind = "text", text = "Helm", width = 160, justifyH = "LEFT" },
    { kind = "text", text = "+120 DPS", width = 90, justifyH = "RIGHT", color = { 0.55, 1, 0.65 } },
    { kind = "button", text = "Equip", width = 60, onClick = function() end },
  },
  onClick = function(row) end,
  onEnter = function(row) end,
  onLeave = function(row) end,
})
```

Column kinds: `icon` (`size`, `texture`, `borderColor`), `text` (`text`, `width`, `justifyH`, `color`, `font`), `button` (`text`, `width`, `height`, `onClick`).

Methods: `SetSelected`, `GetSelected`, `SetEven`, `GetColumn(i)`, `SetColumnText(i, text)`, `SetColumnTexture(i, texture)`. Column widgets live in `row.Columns`.

### `RegisterMovable(frame, opts)`

LibWindow-inspired drag + position persistence. Saves the nearest screen corner (`point` / `relativePoint` / `x` / `y`).

```lua
Lib:RegisterMovable(frame, {
  get = function()
    return db.pos -- { point, relativePoint, x, y } or nil
  end,
  set = function(pos)
    db.pos = pos
  end,
  clamped = true,          -- default true
  enabled = true,          -- start with drag on (default true)
  disableMouseWhenLocked = false,
})
```

Methods on the frame: `SaveLibPosition`, `RestoreLibPosition`, `SetLibMovingEnabled(bool)`, `IsLibMovingEnabled`.

---

## Icons & help

### `CreateIcon(parent, assetKeyOrPath, size)`

Third argument is size (number). Methods: `SetAsset`, `SetIconSize`.

### `CreateTip(parent, opts)`

Small `?` control with tooltip. `text`, `size`, `name`. Method: `SetText`.

### `AttachTooltip(frame, text, anchor?)`

GameTooltip on enter/leave. `anchor` defaults to `ANCHOR_RIGHT`. Safe for buttons; for EditBox wrappers it targets the nested edit box.

---

## Layout & theme helpers

```lua
Lib:ApplyRect(region, { x = 16, y = -60, w = 120, h = 30 })
Lib:ApplyRect(icon, { x = 16, y = -16, size = 28 })
Lib:ApplyRect(close, { x = -10, y = -10 }, "TOPRIGHT")
```

### `CreateStack` / `PlaceBelow` / `PlaceRight`

Tiny layout helpers — not a full Ace Flow/List container system.

```lua
Lib:PlaceBelow(row2, row1, 8)
Lib:PlaceRight(btnB, btnA, 8)

local stack = Lib:CreateStack(parent, {
  direction = "vertical", -- or "horizontal"
  gap = 8,
  padding = 0,
})
stack:SetPoint("TOPLEFT", 0, -40)
stack:Add(Lib:CreateHeader(stack, { text = "Title", width = 200 }))
stack:Add(Lib:CreateLabel(stack, { text = "Body", width = 200, color = "INFO_TEXT" }))
```

Stack methods: `Add(child, gap?)`, `SetGap`, `GetGap`, `GetLast`, `Clear`.

### `RefreshTheme(rootFrame?)`

After `SetThemeColor` / `ApplyProfile`, re-apply visuals to registered widgets (buttons, dropdowns, color pickers, etc.). Pass an optional root to limit the walk.

```lua
Lib:SetThemeColor("ACCENT", 0.2, 0.75, 1, 1)
Lib:RefreshTheme(myPanel) -- or Lib:RefreshTheme() for all registered
```

See [theming.md](theming.md) for `SetThemeColor`, `ApplyProfile`, `RegisterAsset`, etc.

Low-level (advanced): `CreateSVG`, `CreateColorTexture`, `SetSVG`, `SupportsSVG`, `SetAssetRoot`.

---

## Demo

With the **standalone** library TOC enabled, `/mmui` opens a sample product UI that exercises most widgets together.
