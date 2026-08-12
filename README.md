# LibMrMythicalUI-1.0

A [LibStub](https://www.wowace.com/projects/libstub) library of themed UI widgets for World of Warcraft **12.1+** (Midnight), using SVG / VectorGraphics chrome with solid-color fallbacks when SVG APIs are unavailable.

Embed it in your addon, or load the standalone TOC and type `/mmui` for an interactive demo.

## Including the library

Copy this folder to `YourAddon\Libs\LibMrMythicalUI\` and add to your TOC **before** any file that uses the library:

```text
Libs\LibMrMythicalUI\embeds.xml
```

`embeds.xml` loads LibStub (if needed) and the library. Do not load `lib.xml` directly unless you already provide LibStub yourself.

OptionalDeps (if you prefer an external LibStub):

```text
## OptionalDeps: LibStub
```

## Usage

```lua
local Lib = LibStub("LibMrMythicalUI-1.0")

local frame = Lib:CreatePanel(UIParent, {
	name = "MyAddonFrame",
	title = "My Addon",
	width = 520,
	height = 360,
	movable = true,
})
frame:SetPoint("CENTER")
frame:Hide()

local close = Lib:CreateCloseButton(frame, function()
	frame:Hide()
end)
close:SetPoint("TOPRIGHT", -10, -10)

local btn = Lib:CreateButton(frame, {
	text = "Hello",
	onClick = function()
		print("clicked")
	end,
})
btn:SetPoint("TOPLEFT", 16, -48)

SLASH_MYADDON1 = "/myaddon"
SlashCmdList.MYADDON = function()
	frame:SetShown(not frame:IsShown())
end
```

Soft-fail if the library might be missing:

```lua
local Lib = LibStub("LibMrMythicalUI-1.0", true)
if not Lib then return end
```

## Widgets

| Method | Purpose |
| --- | --- |
| `CreatePanel` | Movable dialog / main frame |
| `CreateButton` | Push button (SVG states) |
| `CreateNavTab` | Navigation / filter tab |
| `CreateCloseButton` | Title-bar close control |
| `CreateIcon` | Icon (TGA/BLP or SVG) |
| `CreateHeader` / `CreateLabel` | Typography |
| `CreateDivider` | Horizontal rule |
| `CreateCheckbox` | Check control |
| `CreateEditBox` | Text input |
| `CreateSlider` | Value slider |
| `CreateDropdown` | Dropdown menu |
| `CreateRadialProgress` | Circular progress |
| `CreateStatusBar` | Linear progress |
| `CreateListRow` | Selectable list row |
| `CreateSection` | Titled content block |
| `CreateScrollFrame` | Scrollable viewport |
| `CreateTabGroup` | Tab bar + pages |
| `CreateTip` / `AttachTooltip` | Help / GameTooltip |

## Helpers

| Method | Purpose |
| --- | --- |
| `ApplyRect` | Apply `{x,y,w,h}` / `{size}` to a region |
| `SetThemeColor` / `SetThemeColors` | Override theme colors |
| `SetLayoutValue` / `SetFrameValue` | Override layout / frame tokens |
| `ApplyProfile` / `ResetTheme` | Batch theme apply / restore |
| `RegisterAsset` / `GetAsset` | Custom SVG paths |
| `SetAssetRoot` / `GetAssetRoot` | Override Assets path |
| `SupportsSVG` / `SupportsVectorGraphics` / `SupportsTextureSVG` | Capability probes |
| `GetVersion` | Returns major, minor |

Full option tables and patterns: **[docs/](docs/)**.

## Asset root

When embedded, assets resolve under:

```text
Interface\AddOns\<YourAddon>\Libs\LibMrMythicalUI\Assets\
```

Keep the folder name `LibMrMythicalUI`, or call `Lib:SetAssetRoot(...)` after load.

## Documentation

- [Embedding](docs/embedding.md)
- [Widget reference](docs/widgets.md)
- [Theming](docs/theming.md)
- [UI patterns](docs/patterns.md)

## Requirements

- Interface **120100** or newer for SVG rendering (widgets still construct without it).
- LibStub (bundled).

## License

- **LibStub** (bundled) is public domain; see `LibStub\LibStub.lua`.
- **LibMrMythicalUI** may be embedded and redistributed with third-party addons. Keep the library folder intact; crediting “LibMrMythicalUI” in your addon notes is appreciated.
