--[[
Demo.lua - Product-style /mmui demo for LibMrMythicalUI (standalone TOC)

Shows the library the way addons use it: one composed UI, not a widget zoo.
]]

local Lib = LibStub("LibMrMythicalUI-1.0", true)
if not Lib then
	return
end

local Theme = Lib.Theme

local root
local pages = {}
local navTabs = {}
local activePage = "overview"
local scoreRing
local weeklyBar
local animT = 0
local pulse = true

local state = {
	score = 2840,
	weekly = 0.62,
	filter = "all",
	scale = 100,
	notify = true,
	compact = false,
	player = "",
	selectedRun = 1,
	notes = "",
	accent = { r = 0.85, g = 0.7, b = 0.25, a = 1 },
	demoPos = nil,
}

local RUNS = {
	{ title = "Priory of the Sacred Flame", secondary = "+12 · 28:14 · timed", score = 0.92 },
	{ title = "The Rookery", secondary = "+11 · 31:02 · depleted", score = 0.55 },
	{ title = "Darkflame Cleft", secondary = "+13 · 27:41 · timed", score = 0.98 },
	{ title = "Cinderbrew Meadery", secondary = "+10 · 29:55 · timed", score = 0.8 },
	{ title = "Operation: Floodgate", secondary = "+11 · 33:10 · depleted", score = 0.42 },
	{ title = "Theater of Pain", secondary = "+12 · 30:01 · timed", score = 0.88 },
	{ title = "The Motherlode!!", secondary = "+9 · 26:20 · timed", score = 0.7 },
	{ title = "Eco-Dome Al'dani", secondary = "+14 · 32:48 · depleted", score = 0.35 },
}

local function setStatus(text)
	if root and root.StatusText then
		root.StatusText:SetText(text)
	end
end

local function setPage(id)
	activePage = id
	for pageId, page in pairs(pages) do
		page:SetShown(pageId == id)
	end
	for tabId, tab in pairs(navTabs) do
		tab:SetSelected(tabId == id)
	end
	local labels = { overview = "Overview", runs = "Runs", options = "Options", kit = "Kit" }
	setStatus(labels[id] or id)
end

local function makePage(parent, id)
	local page = CreateFrame("Frame", nil, parent)
	page:SetAllPoints()
	page:Hide()
	pages[id] = page
	return page
end

local function refreshScore()
	local pct = math.min(1, state.score / 3200)
	if scoreRing then
		scoreRing:SetPercent(pct)
	end
	if weeklyBar then
		weeklyBar:SetPercent(state.weekly)
	end
end

local function buildOverview(page)
	local welcome = Lib:CreateHeader(page, { text = "Weekly vault", width = 280 })
	welcome:SetPoint("TOPLEFT", 0, 0)

	local blurb = Lib:CreateLabel(page, {
		text = "A composed panel — the same SVG chrome, theme tokens, and widgets your addon ships.",
		width = 420,
		height = 32,
		color = "INFO_TEXT",
	})
	blurb:SetPoint("TOPLEFT", 0, -28)

	local tip = Lib:CreateTip(page, {
		text = "This is a fictional product UI built only with LibMrMythicalUI widgets.",
		size = 18,
	})
	tip:SetPoint("TOPRIGHT", 0, -2)

	local scoreCard = Lib:CreateSection(page, { title = "Mythic+ rating", width = 200, height = 168 })
	scoreCard:SetPoint("TOPLEFT", 0, -72)

	scoreRing = Lib:CreateRadialProgress(scoreCard.Content, {
		size = 88,
		percent = math.min(1, state.score / 3200),
		feather = 0.12,
	})
	scoreRing:SetPoint("TOP", 0, -4)

	local scoreLabel = Lib:CreateLabel(scoreCard.Content, {
		text = tostring(state.score),
		width = 160,
		color = "ACCENT",
	})
	scoreLabel:SetPoint("BOTTOM", 0, 4)
	scoreLabel.FontString:SetJustifyH("CENTER")
	page.ScoreLabel = scoreLabel

	local goals = Lib:CreateSection(page, { title = "Vault progress", width = 300, height = 168 })
	goals:SetPoint("TOPLEFT", 220, -72)

	Lib:CreateLabel(goals.Content, {
		text = "Great vault unlock",
		width = 260,
		color = "INFO_TEXT",
	}):SetPoint("TOPLEFT", 0, 0)

	weeklyBar = Lib:CreateStatusBar(goals.Content, {
		width = 260,
		height = 18,
		percent = state.weekly,
	})
	weeklyBar:SetPoint("TOPLEFT", 0, -22)

	Lib:CreateLabel(goals.Content, {
		text = "Hero track · 6/8",
		width = 260,
		color = "INFO_TEXT",
	}):SetPoint("TOPLEFT", 0, -52)

	local heroBar = Lib:CreateStatusBar(goals.Content, {
		width = 260,
		height = 14,
		percent = 0.75,
	})
	heroBar:SetPoint("TOPLEFT", 0, -72)
	page.HeroBar = heroBar

	local bump = Lib:CreateButton(goals.Content, {
		text = "Simulate run",
		width = 120,
		onClick = function()
			pulse = false
			state.score = math.min(3200, state.score + 25)
			state.weekly = math.min(1, state.weekly + 0.08)
			refreshScore()
			if page.ScoreLabel then
				page.ScoreLabel:SetText(tostring(state.score))
			end
			setStatus(("Simulated run · score %d"):format(state.score))
		end,
	})
	bump:SetPoint("BOTTOMLEFT", 0, 0)

	local pulseBtn = Lib:CreateButton(goals.Content, {
		text = "Pulse",
		width = 80,
		onClick = function()
			pulse = true
			setStatus("Progress pulse on")
		end,
	})
	pulseBtn:SetPoint("LEFT", bump, "RIGHT", 8, 0)

	local recent = Lib:CreateHeader(page, { text = "Recent activity", width = 240 })
	recent:SetPoint("TOPLEFT", 0, -260)

	local tabs = Lib:CreateTabGroup(page, {
		width = 520,
		height = 130,
		tabWidth = 100,
		tabs = {
			{ text = "Timed", key = "timed" },
			{ text = "Depleted", key = "depleted" },
			{ text = "All", key = "all" },
		},
		selected = "timed",
		onSelect = function(key)
			state.filter = key
			setStatus("Filter → " .. key)
		end,
	})
	tabs:SetPoint("TOPLEFT", 0, -290)

	local function fillTab(pageFrame, predicate)
		local y = -10
		local n = 0
		for _, run in ipairs(RUNS) do
			if predicate(run) and n < 3 then
				local row = Lib:CreateListRow(pageFrame, {
					text = run.title,
					secondary = run.secondary,
					width = 490,
					height = 32,
					even = (n % 2 == 0),
					onClick = function()
						setStatus(run.title)
					end,
				})
				row:SetPoint("TOPLEFT", 8, y)
				y = y - 34
				n = n + 1
			end
		end
	end

	fillTab(tabs._tabs[1].Page, function(r)
		return r.secondary:find("timed", 1, true)
	end)
	fillTab(tabs._tabs[2].Page, function(r)
		return r.secondary:find("depleted", 1, true)
	end)
	fillTab(tabs._tabs[3].Page, function()
		return true
	end)
end

local function buildRuns(page)
	Lib:CreateHeader(page, { text = "Keystone history", width = 280 }):SetPoint("TOPLEFT", 0, 0)
	Lib:CreateLabel(page, {
		text = "Scrollable list rows inside a themed scroll frame — no Blizzard templates required.",
		width = 500,
		color = "INFO_TEXT",
	}):SetPoint("TOPLEFT", 0, -28)

	local filter = Lib:CreateDropdown(page, {
		width = 160,
		items = {
			{ text = "All dungeons", value = "all" },
			{ text = "Timed only", value = "timed" },
			{ text = "Depleted", value = "depleted" },
		},
		value = "all",
		onValueChanged = function(_, value)
			state.filter = value
			setStatus("Runs filter → " .. tostring(value))
		end,
	})
	filter:SetPoint("TOPRIGHT", 0, -24)

	local scroll = Lib:CreateScrollFrame(page, { width = 520, height = 250 })
	scroll:SetPoint("TOPLEFT", 0, -64)

	local child = CreateFrame("Frame", nil, scroll)
	child:SetSize(490, #RUNS * 44 + 16)

	local selectedRows = {}
	for i, run in ipairs(RUNS) do
		local row = Lib:CreateListRow(child, {
			text = run.title,
			secondary = run.secondary,
			width = 480,
			height = 40,
			selected = i == state.selectedRun,
			even = (i % 2 == 0),
			onClick = function()
				state.selectedRun = i
				for idx, r in ipairs(selectedRows) do
					r:SetSelected(idx == i)
				end
				setStatus(("Selected · %s"):format(run.title))
			end,
		})
		row:SetPoint("TOPLEFT", 6, -6 - (i - 1) * 44)
		selectedRows[i] = row

		local mini = Lib:CreateStatusBar(row, {
			width = 72,
			height = 10,
			percent = run.score,
			showLabel = false,
		})
		mini:SetPoint("RIGHT", -10, 0)
	end

	scroll:SetScrollChild(child)

	-- DataRow sample (multi-column) under the list
	Lib:CreateHeader(page, { text = "DataRow sample", width = 200 }):SetPoint("TOPLEFT", 0, -328)
	local dataRow = Lib:CreateDataRow(page, {
		width = 520,
		height = 36,
		even = true,
		columns = {
			{ kind = "icon", size = 28, texture = Lib:ResolveAssetPath(Lib.Assets.LOGO) },
			{ kind = "text", text = "Sample helm", width = 180, justifyH = "LEFT" },
			{ kind = "text", text = "+42 DPS", width = 90, justifyH = "RIGHT", color = { 0.55, 1, 0.65 } },
			{
				kind = "button",
				text = "Equip",
				width = 64,
				onClick = function()
					setStatus("DataRow Equip clicked")
				end,
			},
		},
		onClick = function()
			setStatus("DataRow selected")
		end,
	})
	dataRow:SetPoint("TOPLEFT", 0, -356)
end

local function buildOptions(page)
	Lib:CreateHeader(page, { text = "Options", width = 200 }):SetPoint("TOPLEFT", 0, 0)
	Lib:CreateLabel(page, {
		text = "Settings screens are just sections + form widgets on the same SVG panel.",
		width = 500,
		color = "INFO_TEXT",
	}):SetPoint("TOPLEFT", 0, -28)

	local profile = Lib:CreateSection(page, { title = "Profile", width = 250, height = 150 })
	profile:SetPoint("TOPLEFT", 0, -68)

	Lib:CreateLabel(profile.Content, {
		text = "Display name",
		width = 200,
		color = "INFO_TEXT",
	}):SetPoint("TOPLEFT", 0, 0)

	local edit = Lib:CreateEditBox(profile.Content, {
		placeholder = "Character…",
		width = 210,
		text = state.player,
		onChange = function(_, text)
			state.player = text
			setStatus(text ~= "" and ("Player → " .. text) or "Player cleared")
		end,
	})
	edit:SetPoint("TOPLEFT", 0, -22)

	Lib:CreateCheckbox(profile.Content, {
		text = "Raid warnings",
		checked = state.notify,
		width = 200,
		onClick = function(_, checked)
			state.notify = checked
			setStatus(checked and "Warnings on" or "Warnings off")
		end,
	}):SetPoint("TOPLEFT", 0, -60)

	Lib:CreateCheckbox(profile.Content, {
		text = "Compact list rows",
		checked = state.compact,
		width = 200,
		onClick = function(_, checked)
			state.compact = checked
			setStatus(checked and "Compact on" or "Compact off")
		end,
	}):SetPoint("TOPLEFT", 0, -90)

	local display = Lib:CreateSection(page, { title = "Display", width = 250, height = 150 })
	display:SetPoint("TOPLEFT", 270, -68)

	local scale = Lib:CreateSlider(display.Content, {
		label = "UI scale",
		width = 210,
		min = 80,
		max = 120,
		value = state.scale,
		onValueChanged = function(_, value)
			state.scale = value
			setStatus(("Scale %d%%"):format(math.floor(value + 0.5)))
		end,
	})
	scale:SetPoint("TOPLEFT", 0, 0)

	Lib:CreateLabel(display.Content, {
		text = "Accent path",
		width = 200,
		color = "INFO_TEXT",
	}):SetPoint("TOPLEFT", 0, -58)

	Lib:CreateDropdown(display.Content, {
		width = 210,
		items = {
			{ text = "VectorGraphics", value = "vg" },
			{ text = "Texture SVG", value = "tex" },
			{ text = "Color fallback", value = "fallback" },
		},
		value = Lib:SupportsVectorGraphics() and "vg" or (Lib:SupportsTextureSVG() and "tex" or "fallback"),
		onValueChanged = function(_, value)
			setStatus("Render path → " .. tostring(value))
		end,
	}):SetPoint("TOPLEFT", 0, -80)

	local about = Lib:CreateSection(page, { title = "This panel", width = 520, height = 120 })
	about:SetPoint("TOPLEFT", 0, -240)

	local vg = Lib:SupportsVectorGraphics()
	local tex = Lib:SupportsTextureSVG()
	local path = vg and "CreateVectorGraphics" or (tex and "Texture:SetSVG" or "color fallback")

	Lib:CreateLabel(about.Content, {
		text = ("Chrome is SVG · active path: %s"):format(path),
		width = 480,
		color = "ACCENT",
	}):SetPoint("TOPLEFT", 0, 0)

	Lib:CreateLabel(about.Content, {
		text = "Same SVG chrome and theme tokens power every widget in this library.",
		width = 480,
		height = 40,
		color = "INFO_TEXT",
	}):SetPoint("TOPLEFT", 0, -24)

	Lib:CreateDivider(about.Content, { width = 480 }):SetPoint("TOPLEFT", 0, -64)

	Lib:CreateLabel(about.Content, {
		text = "/mmui toggles this demo · embed via Libs\\LibMrMythicalUI\\embeds.xml",
		width = 480,
		color = "INFO_TEXT",
	}):SetPoint("TOPLEFT", 0, -76)
end

local function buildKit(page)
	Lib:CreateHeader(page, { text = "Competitive kit", width = 280 }):SetPoint("TOPLEFT", 0, 0)
	Lib:CreateLabel(page, {
		text = "Layout helpers, confirm dialog, color picker, multiline, RefreshTheme.",
		width = 500,
		color = "INFO_TEXT",
	}):SetPoint("TOPLEFT", 0, -28)

	local stack = Lib:CreateStack(page, { direction = "vertical", gap = 10 })
	stack:SetPoint("TOPLEFT", 0, -64)
	stack:SetSize(240, 120)

	local h = Lib:CreateHeader(stack, { text = "CreateStack", width = 220 })
	stack:Add(h)
	local a = Lib:CreateButton(stack, {
		text = "PlaceBelow row",
		width = 140,
		onClick = function()
			setStatus("Stack button A")
		end,
	})
	stack:Add(a)
	local b = Lib:CreateButton(stack, {
		text = "Next in stack",
		width = 140,
		onClick = function()
			setStatus("Stack button B")
		end,
	})
	stack:Add(b)

	local side = Lib:CreateButton(page, {
		text = "PlaceRight",
		width = 110,
		onClick = function()
			setStatus("PlaceRight sibling")
		end,
	})
	Lib:PlaceRight(side, stack, 16)

	local confirmDlg
	local openConfirm = Lib:CreateButton(page, {
		text = "ConfirmDialog",
		width = 140,
		variant = "active",
		onClick = function()
			if not confirmDlg then
				confirmDlg = Lib:CreateConfirmDialog(UIParent, {
					title = "Reset weekly?",
					message = "This demo confirm clears the simulated weekly progress bar.",
					confirmText = "Reset",
					cancelText = "Keep",
					onConfirm = function()
						state.weekly = 0
						if weeklyBar then
							weeklyBar:SetPercent(0)
						end
						setStatus("ConfirmDialog → confirmed")
					end,
					onCancel = function()
						setStatus("ConfirmDialog → cancelled")
					end,
				})
			end
			confirmDlg:ShowDialog()
		end,
	})
	Lib:PlaceBelow(openConfirm, stack, 16)

	local color = Lib:CreateColorPicker(page, {
		label = "Accent swatch",
		width = 160,
		r = state.accent.r,
		g = state.accent.g,
		b = state.accent.b,
		a = state.accent.a,
		hasAlpha = true,
		onChanged = function(_, r, g, b, a)
			state.accent.r, state.accent.g, state.accent.b, state.accent.a = r, g, b, a
			Lib:SetThemeColor("ACCENT", r, g, b, a)
			setStatus(("Accent %.2f %.2f %.2f"):format(r, g, b))
		end,
	})
	Lib:PlaceRight(color, openConfirm, 16)

	local refresh = Lib:CreateButton(page, {
		text = "RefreshTheme",
		width = 120,
		onClick = function()
			Lib:RefreshTheme(root)
			setStatus("RefreshTheme applied to demo root")
		end,
	})
	Lib:PlaceRight(refresh, color, 12)

	local notesLabel = Lib:CreateLabel(page, {
		text = "MultiLineEditBox",
		width = 200,
		color = "INFO_TEXT",
	})
	Lib:PlaceBelow(notesLabel, openConfirm, 20)

	local notes = Lib:CreateMultiLineEditBox(page, {
		width = 400,
		height = 100,
		text = state.notes,
		onChange = function(_, text)
			state.notes = text
			setStatus(("Notes · %d chars"):format(#text))
		end,
	})
	Lib:PlaceBelow(notes, notesLabel, 6)

	local movableNote = Lib:CreateLabel(page, {
		text = "Root panel uses RegisterMovable (drag + corner save into demo state).",
		width = 500,
		color = "INFO_TEXT",
	})
	Lib:PlaceBelow(movableNote, notes, 12)

	local longDd = Lib:CreateDropdown(page, {
		width = 180,
		maxMenuHeight = 160,
		items = (function()
			local items = {}
			for i = 1, 20 do
				items[i] = { text = ("Pooled row %02d"):format(i), value = i }
			end
			return items
		end)(),
		value = 1,
		onValueChanged = function(_, value)
			setStatus("Pooled dropdown → " .. tostring(value))
		end,
	})
	Lib:PlaceRight(longDd, notes, 16)
end

local function buildDemo()
	root = Lib:CreatePanel(UIParent, {
		name = "LibMrMythicalUIDemoFrame",
		title = "Vault Desk",
		width = 760,
		height = 520,
		movable = false,
		frameStrata = "DIALOG",
	})
	root:SetPoint("CENTER")

	Lib:RegisterMovable(root, {
		get = function()
			return state.demoPos
		end,
		set = function(pos)
			state.demoPos = pos
		end,
	})

	local close = Lib:CreateCloseButton(root, function()
		root:Hide()
	end)
	close:SetPoint("TOPRIGHT", -10, -10)
	Lib:AttachTooltip(close, "Close Vault Desk")

	local subtitle = Lib:CreateLabel(root, {
		text = "Demo product · LibMrMythicalUI",
		width = 280,
		color = "INFO_TEXT",
	})
	subtitle:SetPoint("TOPLEFT", 16, -14)

	local nav = CreateFrame("Frame", nil, root)
	nav:SetPoint("TOPLEFT", 16, -48)
	nav:SetSize(132, 400)
	local navBg = Lib:CreateColorTexture(nav, Theme.COLORS.NAV_BACKGROUND, "BACKGROUND")
	navBg:SetAllPoints()

	local navItems = {
		{ id = "overview", text = "Overview" },
		{ id = "runs", text = "Runs" },
		{ id = "options", text = "Options" },
		{ id = "kit", text = "Kit" },
	}
	for i, info in ipairs(navItems) do
		local tab = Lib:CreateNavTab(nav, {
			text = info.text,
			id = info.id,
			width = 112,
			onClick = function()
				setPage(info.id)
			end,
		})
		tab:SetPoint("TOPLEFT", 10, -12 - (i - 1) * 40)
		navTabs[info.id] = tab
	end

	local content = CreateFrame("Frame", nil, root)
	content:SetPoint("TOPLEFT", 160, -48)
	content:SetPoint("BOTTOMRIGHT", -20, 32)

	buildOverview(makePage(content, "overview"))
	buildRuns(makePage(content, "runs"))
	buildOptions(makePage(content, "options"))
	buildKit(makePage(content, "kit"))

	local status = root:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	status:SetPoint("BOTTOMLEFT", 16, 10)
	status:SetPoint("BOTTOMRIGHT", -16, 10)
	status:SetJustifyH("LEFT")
	status:SetText("Overview")
	Theme.ApplyVertexColor(status, Theme.COLORS.INFO_TEXT)
	root.StatusText = status

	root:SetScript("OnUpdate", function(_, elapsed)
		if not root:IsShown() or activePage ~= "overview" or not pulse then
			return
		end
		animT = animT + elapsed
		local wave = (math.sin(animT * 1.2) + 1) * 0.5
		if weeklyBar then
			weeklyBar:SetPercent(0.45 + wave * 0.35)
		end
	end)

	setPage("overview")
	refreshScore()
end

local function toggleDemo()
	if root and root:IsShown() then
		root:Hide()
		return
	end
	if not root then
		buildDemo()
	end
	root:Show()
end

SLASH_LIBMRMYTHICALUI1 = "/mmui"
SlashCmdList.LIBMRMYTHICALUI = toggleDemo

local banner = CreateFrame("Frame")
banner:RegisterEvent("PLAYER_LOGIN")
banner:SetScript("OnEvent", function()
	if DEFAULT_CHAT_FRAME then
		DEFAULT_CHAT_FRAME:AddMessage(
			"|cffd9b340LibMrMythicalUI:|r |cffffffff/mmui|r opens the component demo."
		)
	end
end)
