# Theming & assets

Defaults live in `Theme.lua` (from `design\tokens.json`). Override at runtime without editing widget files.

## Colors

Keys on `Lib.Theme.COLORS` include:

`PANEL_BG`, `PANEL_BORDER`, `NAV_BACKGROUND`, `BUTTON_BG`, `BUTTON_BG_HOVER`, `BUTTON_BG_ACTIVE`, `BUTTON_BORDER`, `TEXT`, `INFO_TEXT`, `DISABLED`, `ACCENT`, `PROGRESS_TRACK`, `PROGRESS_FILL`, `EVEN_ROW`, `ODD_ROW`

Values are `{ r, g, b, a }` (0–1).

```lua
local Lib = LibStub("LibMrMythicalUI-1.0")

Lib:SetThemeColor("ACCENT", 0.2, 0.75, 1, 1)
Lib:SetThemeColors({
	TEXT = { r = 0.95, g = 0.95, b = 0.95, a = 1 },
	PANEL_BG = { r = 0.05, g = 0.06, b = 0.08, a = 0.94 },
})
```

Theme reads apply when widgets refresh or are created. After mid-session color changes, call:

```lua
Lib:SetThemeColor("ACCENT", 0.2, 0.75, 1, 1)
Lib:RefreshTheme(myPanel) -- optional root; omit to refresh all registered widgets
```

`RefreshTheme` walks widgets registered via `RegisterThemeable` (buttons, dropdowns, color pickers, multiline editors, confirm dialogs, stacks) and invokes `_RefreshTheme` / `_RefreshVisual` / `_Refresh` when present.

## Layout & frame

```lua
Lib:SetLayoutValue("BUTTON_HEIGHT", 28)
Lib:SetLayoutValue("BUTTON_WIDTH", 140)
Lib:SetFrameValue("WIDTH", 720)
Lib:SetThemeSection("LAYOUT", {
	PADDING = 12,
	NAV_TAB_WIDTH = 128,
})
```

See `Theme.LAYOUT` / `Theme.FRAME` in `Theme.lua`.

## Custom assets

```lua
Lib:RegisterAsset("LOGO", "Interface\\AddOns\\MyAddon\\Media\\logo.tga")
Lib:RegisterAsset("LOGO", "icons\\logo.tga") -- relative to Assets\

Lib:CreateIcon(parent, "LOGO", 32)
Lib:CreateIcon(parent, "Interface\\AddOns\\MyAddon\\Media\\logo.tga", 32)
```

Default `Lib.Assets` keys include panel / button / nav / close / logo / progress chrome.

## Profiles

```lua
Lib:ApplyProfile({
	colors = {
		ACCENT = { r = 0.85, g = 0.7, b = 0.25, a = 1 },
	},
	layout = {
		BUTTON_HEIGHT = 30,
	},
	frame = {
		WIDTH = 850,
	},
	assets = {
		LOGO = "Interface\\AddOns\\MyAddon\\Media\\logo.tga",
	},
})

Lib:ResetTheme()
```

Useful for SavedVariables skins or shared skin tables across your addons.

## Design tokens file

Canonical defaults: `design\tokens.json`. Prefer updating that file (and regenerating `Theme.lua` with your usual workflow) instead of hand-editing generated theme output.

## SVG capability

```lua
if not Lib:SupportsSVG() then
	-- Flat color chrome; still usable
end
```

`CreateSVG` probes once and selects VectorGraphics, Texture SVG, or color fallback.
