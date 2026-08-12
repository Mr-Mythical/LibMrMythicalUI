# Embedding

## Install

1. Copy the `LibMrMythicalUI` folder (containing `embeds.xml`, `lib.xml`, `Core.lua`, `Assets\`, `Widgets\`) to:

```text
Interface\AddOns\YourAddon\Libs\LibMrMythicalUI\
```

2. In `YourAddon.toc`, load the embed **before** files that call the library:

```text
## Interface: 120100
## Title: Your Addon
## Notes: Uses LibMrMythicalUI
## OptionalDeps: LibStub

Libs\LibMrMythicalUI\embeds.xml
YourAddon.lua
```

`embeds.xml` loads LibStub (when needed) and `lib.xml`.

### Standalone load

Enabling **LibMrMythicalUI** as its own addon loads the library globally and registers `/mmui` (demo UI). For shipping, prefer **embedding** so users install a single package.

## LibStub

```lua
local Lib = LibStub("LibMrMythicalUI-1.0")
```

```lua
local Lib = LibStub("LibMrMythicalUI-1.0", true)
if not Lib then return end
```

- Major: `LibMrMythicalUI-1.0`
- Minor: defined in `Core.lua`; a newer embed replaces an older minor automatically
- Do not rename the embed folder unless you also call `SetAssetRoot`

Default asset root when embedded:

```text
Interface\AddOns\<YourAddon>\Libs\LibMrMythicalUI\Assets\
```

## Minimal panel

```lua
local ADDON, ns = ...
local Lib = LibStub("LibMrMythicalUI-1.0")

ns.frame = Lib:CreatePanel(UIParent, {
	name = ADDON .. "MainFrame",
	title = "Your Addon",
	width = 640,
	height = 420,
	movable = true,
	frameStrata = "DIALOG",
})
ns.frame:SetPoint("CENTER")
ns.frame:Hide()

local close = Lib:CreateCloseButton(ns.frame, function()
	ns.frame:Hide()
end)
close:SetPoint("TOPRIGHT", -10, -10)

SLASH_YOURADDON1 = "/youraddon"
SlashCmdList.YOURADDON = function()
	ns.frame:SetShown(not ns.frame:IsShown())
end
```

## Assets

SVG files ship under `Libs\LibMrMythicalUI\Assets\`. Register overrides:

```lua
Lib:RegisterAsset("LOGO", "Interface\\AddOns\\YourAddon\\Media\\logo.tga")
-- or relative to the library Assets folder:
Lib:RegisterAsset("LOGO", "icons\\logo.tga")
```

Non-standard install path:

```lua
Lib:SetAssetRoot("Interface\\AddOns\\YourAddon\\Libs\\LibMrMythicalUI\\Assets\\")
```

## Capability checks

```lua
if Lib:SupportsSVG() then
	-- VectorGraphics and/or Texture:SetSVG available
end

local major, minor = Lib:GetVersion()
```

Without SVG APIs, widgets still build using solid `Theme.COLORS` fills.

## Updating

1. Edit the **canonical** tree at repo-root `LibMrMythicalUI/`.
2. Sync embeds into the four product addons:

```powershell
# From Addons repo root (Windows)
.\scripts\sync-lib-embeds.ps1
```

```bash
# macOS / Linux / Git Bash
./scripts/sync-lib-embeds.sh
```

The sync mirrors `LibMrMythicalUI/` into:

- `MrMythical\Libs\LibMrMythicalUI\`
- `MrMythicalGearCheck\Libs\LibMrMythicalUI\`
- `MrMythicalDpsPredictor\Libs\LibMrMythicalUI\`

It excludes standalone-only paths (`LibMrMythicalUI.toc`, `demo/`, `docs/`, `design/`, `README.md`).

3. No TOC change is required if the embed path is unchanged.
4. Check [widgets.md](widgets.md) when the LibStub minor increases.

For a single external addon (not this monorepo), replace `YourAddon\Libs\LibMrMythicalUI\` with a newer copy and keep your own Media / layout outside that folder.

## Library boundaries

Keep product screens, SavedVariables, and slash commands in **your** addon. LibMrMythicalUI only provides widgets, theme tokens, and SVG helpers.
