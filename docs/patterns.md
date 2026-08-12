# UI patterns

Recipes that match how real addons use LibMrMythicalUI. All snippets assume:

```lua
local Lib = LibStub("LibMrMythicalUI-1.0")
```

For a full composed example, load the standalone library TOC and run **`/mmui`**.

---

## 1. Movable main window + close

```lua
local frame = Lib:CreatePanel(UIParent, {
  name = "MyAddon_Main",
  title = "My Addon",
  width = 720,
  height = 460,
})
Lib:RegisterMovable(frame, {
  get = function() return MyAddonDB.pos end,
  set = function(pos) MyAddonDB.pos = pos end,
})
if not frame:GetPoint() then
  frame:SetPoint("CENTER")
end
frame:Hide()

local close = Lib:CreateCloseButton(frame, function() frame:Hide() end)
close:SetPoint("TOPRIGHT", -10, -10)
Lib:AttachTooltip(close, "Close")
```

---

## 2. Left nav + content pages

```lua
local nav = CreateFrame("Frame", nil, frame)
nav:SetPoint("TOPLEFT", 16, -48)
nav:SetSize(140, 380)
Lib:CreateColorTexture(nav, Lib.Theme.COLORS.NAV_BACKGROUND, "BACKGROUND"):SetAllPoints()

local content = CreateFrame("Frame", nil, frame)
content:SetPoint("TOPLEFT", 168, -48)
content:SetPoint("BOTTOMRIGHT", -20, 24)

local pages, tabs = {}, {}

local function show(id)
  for k, p in pairs(pages) do p:SetShown(k == id) end
  for k, t in pairs(tabs) do t:SetSelected(k == id) end
end

local function addPage(id, label, index, build)
  local page = CreateFrame("Frame", nil, content)
  page:SetAllPoints()
  page:Hide()
  pages[id] = page
  build(page)

  local tab = Lib:CreateNavTab(nav, {
    text = label,
    width = 120,
    onClick = function() show(id) end,
  })
  tab:SetPoint("TOPLEFT", 10, -12 - (index - 1) * 40)
  tabs[id] = tab
end

addPage("home", "Home", 1, function(page)
  Lib:CreateHeader(page, { text = "Home", width = 300 }):SetPoint("TOPLEFT", 0, 0)
end)

addPage("settings", "Settings", 2, function(page)
  Lib:CreateHeader(page, { text = "Settings", width = 300 }):SetPoint("TOPLEFT", 0, 0)
end)

show("home")
```

---

## 3. Settings form

```lua
local section = Lib:CreateSection(parent, {
  title = "General",
  width = 280,
  height = 160,
})
section:SetPoint("TOPLEFT", 0, -40)

Lib:CreateEditBox(section.Content, {
  placeholder = "Character name…",
  width = 240,
  onChange = function(_, text)
    -- save to your SavedVariables
  end,
}):SetPoint("TOPLEFT", 0, 0)

Lib:CreateCheckbox(section.Content, {
  text = "Enable alerts",
  checked = true,
  onClick = function(_, checked) end,
}):SetPoint("TOPLEFT", 0, -40)

Lib:CreateSlider(section.Content, {
  label = "Scale",
  width = 240,
  min = 80,
  max = 120,
  value = 100,
  onValueChanged = function(_, value) end,
}):SetPoint("TOPLEFT", 0, -78)
```

---

## 4. Scrollable list of rows

```lua
local scroll = Lib:CreateScrollFrame(parent, { width = 400, height = 260 })
scroll:SetPoint("TOPLEFT", 0, -40)

local entries = { "Alpha", "Beta", "Gamma" } -- your data
local child = CreateFrame("Frame", nil, scroll)
child:SetSize(380, #entries * 36 + 8)

local selected = 1
local rows = {}
for i, name in ipairs(entries) do
  local row = Lib:CreateListRow(child, {
    text = name,
    secondary = "Details…",
    width = 370,
    height = 32,
    selected = i == selected,
    even = (i % 2 == 0),
    onClick = function()
      selected = i
      for j, r in ipairs(rows) do r:SetSelected(j == i) end
    end,
  })
  row:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 36)
  rows[i] = row
end

scroll:SetScrollChild(child)
```

---

## 5. Tab group with pages

```lua
local group = Lib:CreateTabGroup(parent, {
  width = 480,
  height = 200,
  tabs = {
    { text = "Timed", key = "timed" },
    { text = "All", key = "all" },
  },
  selected = "timed",
  onSelect = function(key) end,
})
group:SetPoint("TOPLEFT", 0, -40)

Lib:CreateLabel(group._tabs[1].Page, {
  text = "Timed runs go here.",
  width = 440,
  color = "INFO_TEXT",
}):SetPoint("TOPLEFT", 12, -12)
```

---

## 6. Progress dashboard

```lua
local ring = Lib:CreateRadialProgress(parent, {
  size = 96,
  percent = 0.72,
})
ring:SetPoint("TOPLEFT", 16, -40)

local bar = Lib:CreateStatusBar(parent, {
  width = 240,
  height = 18,
  percent = 0.45,
})
bar:SetPoint("LEFT", ring, "RIGHT", 24, 0)

-- later:
ring:SetPercent(0.9)
bar:SetPercent(0.9)
```

---

## 7. Multi-window addon

Keep a table of frames; one slash command toggles by name:

```lua
ns.windows = ns.windows or {}

ns.windows.main = Lib:CreatePanel(UIParent, {
  name = "MyAddon_Main",
  title = "Main",
  width = 500,
  height = 360,
  movable = true,
})
ns.windows.config = Lib:CreatePanel(UIParent, {
  name = "MyAddon_Config",
  title = "Config",
  width = 400,
  height = 300,
  movable = true,
})

for _, f in pairs(ns.windows) do
  f:Hide()
  local c = Lib:CreateCloseButton(f, function() f:Hide() end)
  c:SetPoint("TOPRIGHT", -10, -10)
end

SlashCmdList.MYADDON = function(msg)
  msg = (msg or ""):lower():match("^%s*(.-)%s*$")
  local f = ns.windows[msg] or ns.windows.main
  if f then f:SetShown(not f:IsShown()) end
end
```

---

## 8. Consumer-owned layout tables

Keep positions in your addon (JSON → generated Lua, or a plain table):

```lua
local layout = {
  close = { x = -10, y = -10 },
  title = { x = 16, y = -48, w = 200, h = 24 },
}

local close = Lib:CreateCloseButton(frame, function() frame:Hide() end)
Lib:ApplyRect(close, layout.close, "TOPRIGHT")

local header = Lib:CreateHeader(frame, { text = "Title" })
Lib:ApplyRect(header, layout.title)
```

Mr. Mythical keeps screen positions in the consumer addon (not in this LibStub) so the library stays reusable.

---

## 9. Soft dependency

If the library might be missing:

```lua
local Lib = LibStub and LibStub("LibMrMythicalUI-1.0", true)
if not Lib then
  -- fall back to CreateFrame UI, or print a message
  return
end
```

When you **embed** via `embeds.xml`, the library is always present for that addon.

---

## 10. UIDropDownMenu → CreateDropdown

Replace Blizzard dropdown templates with Lib dropdowns:

```lua
-- Before
local dd = CreateFrame("Frame", "MyDrop", parent, "UIDropDownMenuTemplate")
UIDropDownMenu_SetWidth(dd, 160)
UIDropDownMenu_Initialize(dd, function(_, level)
  local info = UIDropDownMenu_CreateInfo()
  info.text = "Alpha"
  info.func = function() UIDropDownMenu_SetText(dd, "Alpha") end
  UIDropDownMenu_AddButton(info, level)
end)

-- After
local dd = Lib:CreateDropdown(parent, {
  width = 160,
  items = {
    { text = "Alpha", value = "alpha" },
    { text = "Beta", value = "beta" },
  },
  value = "alpha",
  onValueChanged = function(self, value)
    -- persist / refresh
  end,
})

-- Dynamic rebuild later:
dd:SetItems(buildItems())
dd:SetValue(current, true) -- silent
```

Tips:

- Prefer `{ text, value }` lists from your data layer (see DpsPredictor `LootControls:getInstanceItems` / `getIlvlItems`).
- Call `SetWidth` on the Lib dropdown (not `UIDropDownMenu_SetWidth`).
- Tooltips: hook `dropdown.Button` OnEnter/OnLeave (same as Blizzard's nested Button).

---

## 11. Confirm dialog + layout helpers

```lua
local stack = Lib:CreateStack(parent, { direction = "vertical", gap = 10 })
stack:SetPoint("TOPLEFT", 0, -40)
stack:Add(Lib:CreateHeader(stack, { text = "Danger zone", width = 240 }))
local wipeBtn = Lib:CreateButton(stack, {
  text = "Reset data",
  width = 140,
  onClick = function()
    local dlg = Lib:CreateConfirmDialog(UIParent, {
      title = "Reset data?",
      message = "All local caches will be cleared.",
      confirmText = "Reset",
      onConfirm = function()
        -- wipe SavedVariables / rebuild UI
      end,
    })
    dlg:ShowDialog()
  end,
})
stack:Add(wipeBtn)

local notes = Lib:CreateMultiLineEditBox(parent, {
  width = 320,
  height = 90,
  placeholder = nil,
  onChange = function(_, text) end,
})
Lib:PlaceBelow(notes, stack, 16)

local accent = Lib:CreateColorPicker(parent, {
  label = "Accent",
  r = 0.85, g = 0.7, b = 0.25,
  onChanged = function(_, r, g, b, a)
    Lib:SetThemeColor("ACCENT", r, g, b, a)
    Lib:RefreshTheme(frame)
  end,
})
Lib:PlaceRight(accent, notes, 16)
```

---

## AceConfig vs LibMrMythicalUI

Use **AceConfig/AceGUI** when you want option-table driven settings panels and Blizzard Options integration. Use **LibMrMythicalUI** for branded product windows (advisors, vault desks, loot tools). Full table: [migration.md](migration.md).
