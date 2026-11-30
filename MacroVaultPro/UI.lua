-- MacroVaultPro - the window: macro browser, tool palette, library and editor
local ADDON_NAME, MV = ...
MV = MV or _G.MacroVaultPro or {}

local UI = { searchHosts = {} }
MV.UI = UI

local WIDTH, HEIGHT = 1280, 790
local MAST_HEIGHT, RAIL_HEIGHT = 55, 38
local BAND_HEIGHT = MAST_HEIGHT + RAIL_HEIGHT
local CONTENT_TOP = BAND_HEIGHT + 63
local WELCOME_HEIGHT = 640

local Skin = MV.Skin
local C = Skin.colors
local function Preference(key)
    if MV.preferences then return MV.preferences:Get(key) end
    local db = MacroVaultProDB or {}
    if key == "sortBySlot" then return db.macroSort == "slot" end
    if key == "hideGuide" then return db.hideGuide ~= false end
    return db[key]
end

local function SetPreference(key, value)
    if MV.preferences then return MV.preferences:Set(key, value) end
    MacroVaultProDB = MacroVaultProDB or {}
    if key == "sortBySlot" then
        MacroVaultProDB.macroSort = value and "slot" or "name"
    elseif key == "welcomeHidden" and value == false then
        MacroVaultProDB[key] = nil
    else
        MacroVaultProDB[key] = value
    end
end
local ACCENT, TEXT, MUTED, MINT = C.accent, C.text, C.textDim, C.success
local ACTIVE_BAR = C.accent
local TAB_SELECTION = C.selected
local INSPECTOR_FILL = C.scrim
local TREE_SELECTION = C.selected
local glyph = Skin.Glyph
local CORAL = C.danger
local FEEDBACK = {
	select = { color = ACCENT, sound = "IG_QUEST_LIST_SELECT", soundID = 875, priority = 1 },
	pickup = { color = ACCENT, sound = "IG_CHARACTER_INFO_TAB", soundID = 841, priority = 2, strength = 0.14, duration = 0.060 },
	success = { color = MINT, sound = "IG_MAINMENU_OPTION_CHECKBOX_ON", soundID = 856, priority = 3, strength = 0.24, duration = 0.085 },
	blocked = { color = CORAL, sound = "IG_MAINMENU_OPTION_CHECKBOX_OFF", soundID = 857, priority = 3, strength = 0.32, duration = 0.110 },
}
local FEEDBACK_INTERVAL = 0.18
local FEEDBACK_OUTCOMES = {
	off = "off",
	playing = "playing",
	started = "playback accepted",
	inactive = "playback unavailable",
	noDevice = "no controller detected",
	disabled = "gamepad input disabled",
	sent = "pulse requested",
	unavailable = "API unavailable",
}
local TAB_NAMES = {
	welcome = "Welcome",
	macros = "My macros", maker = "Maker", tools = "Tools",
	library = "Library", editor = "Editor", sheet = "Sheet",
	skills = "Macro Skills",
}
local TABS = {
	{ id = "welcome", icon = "house", terms = "home overview start guide" },
	{ id = "macros", icon = "layers", terms = "saved browse pickup delete" },
	{ id = "maker", icon = "icon-skill", terms = "drafts tree build sequence conditions spellbook" },
	{ id = "library", icon = "guides", terms = "presets class templates recipes" },
	{ id = "editor", icon = "icon-note", terms = "write text syntax edit code" },
	{ id = "sheet", icon = "window", terms = "grid layout slots arrange organize" },
	{ id = "tools", icon = "gear", terms = "settings feedback sound rumble" },
	{ id = "skills", icon = "link", terms = "learn lessons examples tokens" },
}
local TAB_DESCRIPTIONS = {
	macros = "Open, edit, or pick up a saved macro.",
	maker = "Build a sequence, set targeting, and preview the macro.",
	library = "Browse class presets and see what each macro does.",
	editor = "Write macro commands or stage pieces from Syntax.",
	sheet = "Arrange your saved macros in a grid.",
	tools = "Open WoW's macro and debugging tools.",
	skills = "Learn commands, conditions, and Lua through class examples.",
}
local SEARCH_LABELS = {
	macros = "Search your macros", maker = "Search macros to add",
	library = "Search templates", sheet = "Search macros to arrange",
}
local SEARCH_LISTS = {
	macros = "macroList", maker = "makerList", library = "libraryList", sheet = "sheetList",
}
local TAB_STEPS = {
	macros = {
		{ "Find a macro", "Search by name, then click a macro to preview it." },
		{ "Choose what to do", "Review the body, then edit, duplicate, add to Maker, or delete the macro." },
		{ "Put it on a bar", "Drag the macro icon to an action bar, or use Pick up." },
	},
	maker = {
		{ "Add steps", "Click a + to insert at that point, or drag a source icon onto a gap." },
		{ "Review the sequence", "Click a spell to set or drag targets and conditions. Drag steps to reorder." },
		{ "Build and place", "Build the macro, click Pick up, and drag its icon to your action bar." },
	},
	library = {
		{ "Find a template", "My class shows your presets. Click a class in Class packs to browse another." },
		{ "Review the preset", "Read When to use it, check the required spells, and choose a scope." },
		{ "Use the macro", "Create & pick up puts it on your cursor. Use the Maker action to add it to your tree." },
	},
	editor = {
		{ "Set up the macro", "Enter a name. For a new macro, choose who can use it under Scope." },
		{ "Write the body", "Use Skills for examples, or Clear to discard the draft and start fresh." },
		{ "Save and place", "Save your macro. The button becomes Pick up when the macro is ready." },
	},
	sheet = {
		{ "Choose a layout", "Pick Shared or This character, then drag a macro icon onto a plus tile." },
		{ "Arrange your slots", "Drag between slots to reorder. Right-click to clear. Undo reverses the last change." },
		{ "Open a macro", "Click a filled slot to open My macros. Changes to the layout save as you go." },
	},
	tools = {
		{ "Find a tool", "Read the label and command. Hover over a tool to see what it does." },
		{ "Run it", "Click a tool. If combat blocks it, retry after combat ends." },
		{ "Check the result", "Look for the client window, a chat message, or feedback at the bottom." },
	},
	skills = {
		{ "Choose a lesson", "Click a skill to see how your class can use it." },
		{ "Try the example", "Click Try in Editor when available. Edit any spell names or other placeholders." },
		{ "Save and test", "Save in Editor, then use Pick up to put the macro on a bar and try it." },
	},
}

local ROW_HEIGHT = 52
local MAKER_ROW_HEIGHT = 74
local MAKER_TREE_START = 54
local MAKER_NODE_HEIGHT = 54
local MAKER_GAP_SIZE = 19

local function editorDraftKey(ui)
	return string.format("%q%q%q%q", ui.editorName:GetText() or "", ui.editorIcon:GetText() or "",
		ui.editorBody:GetText() or "", ui.editorScope or "")
end

local function sameMacro(original, current)
	return original and current and original.name == current.name
		and original.scope == current.scope and original.body == current.body
		and original.icon == current.icon
end

-------------------------------------------------------------------------------
-- Small drawing helpers
-------------------------------------------------------------------------------

local function NaturalWidth(label)
	return label.GetUnboundedStringWidth and label:GetUnboundedStringWidth() or label:GetStringWidth()
end

local function Text(parent, size, color, justify)
	local fs = parent:CreateFontString(nil, "ARTWORK")
	Skin.Font(fs, size or 13, "", size and size >= 15)

	fs:SetJustifyH(justify or "LEFT")
	local c = color or TEXT
	Skin.Paint(fs, c, "SetTextColor")
	return fs
end

local function Paint(region, color)
	local texture = region:CreateTexture(nil, "BACKGROUND")
	texture:SetAllPoints(region)
	Skin.Paint(texture, color, "SetColorTexture")
	return texture
end

local function Border(region, r, g, b, a)
	local edges = {}

	local top = region:CreateTexture(nil, "BORDER")
	top:SetColorTexture(r, g, b, a)
	top:SetHeight(1)
	top:SetPoint("TOPLEFT", 0, 0)
	top:SetPoint("TOPRIGHT", 0, 0)
	edges[#edges + 1] = top

	local bottom = region:CreateTexture(nil, "BORDER")
	bottom:SetColorTexture(r, g, b, a)
	bottom:SetHeight(1)
	bottom:SetPoint("BOTTOMLEFT", 0, 0)
	bottom:SetPoint("BOTTOMRIGHT", 0, 0)
	edges[#edges + 1] = bottom

	local left = region:CreateTexture(nil, "BORDER")
	left:SetColorTexture(r, g, b, a)
	left:SetWidth(1)
	left:SetPoint("TOPLEFT", 0, 0)
	left:SetPoint("BOTTOMLEFT", 0, 0)
	edges[#edges + 1] = left

	local right = region:CreateTexture(nil, "BORDER")
	right:SetColorTexture(r, g, b, a)
	right:SetWidth(1)
	right:SetPoint("TOPRIGHT", 0, 0)
	right:SetPoint("BOTTOMRIGHT", 0, 0)
	edges[#edges + 1] = right

	region.borderEdges = edges
	return edges
end

local function SetBorderColor(region, r, g, b, a)
	if region.surface then region.surface:SetBorderColor(r, g, b, a) end
	for _, edge in ipairs(region.borderEdges or {}) do
		edge:SetColorTexture(r, g, b, a)
	end
end

local function showIf(region, condition)
	if condition then
		region:Show()
	else
		region:Hide()
	end
end

local function CursorOver(region)
	if not region or not region:IsVisible() then return false end
	local scale = region:GetEffectiveScale()
	local x, y = GetCursorPosition()
	local left, right, bottom, top = region:GetLeft(), region:GetRight(), region:GetBottom(), region:GetTop()
	return scale and scale > 0 and x and y and left and right and bottom and top
		and x / scale >= left and x / scale <= right and y / scale >= bottom and y / scale <= top
end

-------------------------------------------------------------------------------
-- Aurora surfaces shared by the workbench tabs
-------------------------------------------------------------------------------

local ActionSkillIcon = Skin.ActionIcon
local actionIconFor = Skin.ResolveActionIcon

local function StylePane(frame, role)
	local color = C[role or "panel"]
    local surface = Skin.Panel(frame, nil, nil, role == "sidebar" and "sidebar" or "panel", color)
    surface:SetColorTexture(unpack(color))
	return frame
end

local function Card(frame, role)
	local color = C[role or "control"]
    local kind = Polestar and frame:IsObjectType("EditBox") and "editbox"
        or Polestar and frame:IsObjectType("Button") and "button"
        or role == "scrim" and "inset" or "panel"
    frame.surface = Skin.Panel(frame, nil, nil, kind, color)
    frame.surface:SetColorTexture(unpack(color))
end

local function Divider(parent, top, x)
	local line = parent:CreateTexture(nil, "BORDER")
	local anchor = top and "TOP" or "BOTTOM"
	line:SetPoint(anchor .. "LEFT", x or 0, 0)
	line:SetPoint(anchor .. "RIGHT", -(x or 0), 0)
	line:SetHeight(1)
	Skin.Paint(line, C.divider, "SetColorTexture")
	return line
end

local function Subsection(parent, title, x, y)
	local label = Text(parent, 12, MUTED)
	label:SetPoint("TOPLEFT", x, y)
	label:SetText(title)
	local line = parent:CreateTexture(nil, "BORDER")
	line:SetPoint("LEFT", label, "RIGHT", 8, 0)
	line:SetPoint("RIGHT", parent, "TOPRIGHT", -x, y - 7)
	line:SetHeight(1)
	Skin.Paint(line, C.divider, "SetColorTexture")
	return label
end

local function ActionFooter(panel)
	local footer = CreateFrame("Frame", nil, panel)
	footer:SetHeight(46)
	footer:SetPoint("TOPLEFT", panel, "BOTTOMLEFT", 0, -2)
	footer:SetPoint("TOPRIGHT", panel, "BOTTOMRIGHT", 0, -2)
	Paint(footer, C.footer)
	Divider(footer, true)
	return footer
end

local function Section(parent, title)
	local band = CreateFrame("Frame", nil, parent)
	band:SetPoint("TOPLEFT", 1, -1)
	band:SetPoint("TOPRIGHT", -1, -1)
	band:SetHeight(39)
	Divider(band, false, 12)
	local label = Text(band, 17, TEXT)
	label:SetPoint("LEFT", 13, 0)
	label:SetPoint("RIGHT", -10, 0)
	label:SetText(title)
	return label
end

local function matches(haystack, needle)
	if not needle or needle == "" then return true end
	return (haystack or ""):lower():find(needle, 1, true) ~= nil
end

local function makerSpellbook()
	local items, seen = {}, {}
	local function add(name, icon)
		if type(name) ~= "string" or name == "" or seen[name] then return end
		seen[name] = true
		items[#items + 1] = { key = name, name = name, kind = "spell", icon = icon or 134400 }
	end
	local modern = C_SpellBook
	local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
	local spellType = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell
	if modern and bank and spellType and modern.GetNumSpellBookSkillLines
		and modern.GetSpellBookSkillLineInfo and modern.GetSpellBookItemInfo then
		for tab = 1, (modern.GetNumSpellBookSkillLines() or 0) do
			local line = modern.GetSpellBookSkillLineInfo(tab)
			if line and not line.shouldHide and not line.offSpecID then
				for slot = line.itemIndexOffset + 1, line.itemIndexOffset + line.numSpellBookItems do
					local entry = modern.GetSpellBookItemInfo(slot, bank)
					if entry and entry.itemType == spellType and not entry.isPassive and not entry.isOffSpec then
						add(entry.name, entry.iconID)
					end
				end
			end
		end
		if #items > 0 then return items end
	end
	local getName = GetSpellBookItemName or GetSpellName
	local getTexture = GetSpellBookItemTexture or GetSpellTexture
	if not (GetNumSpellTabs and GetSpellTabInfo and getName) then return items end
	local book = BOOKTYPE_SPELL or "spell"
	for tab = 1, (GetNumSpellTabs() or 0) do
		local _, _, offset, count = GetSpellTabInfo(tab)
		for slot = (offset or 0) + 1, (offset or 0) + (count or 0) do
			local kind = not GetSpellBookItemInfo or GetSpellBookItemInfo(slot, book) == "SPELL"
			local name = kind and getName(slot, book)
			local passive = IsPassiveSpell and IsPassiveSpell(slot, book)
			if name and not passive then add(name, getTexture and getTexture(slot, book)) end
		end
	end
	return items
end

local function AttachTooltip(frame, title, lines, anchor)
	frame:SetScript("OnEnter", function(self)
		if Skin.Tooltip(self, anchor or "ANCHOR_RIGHT", title, lines) then return end
		GameTooltip:SetOwner(self, anchor or "ANCHOR_RIGHT")
		GameTooltip:SetText(title, 1, 1, 1, 1, true)
		for _, line in ipairs(lines) do
			if line and line ~= "" then
				GameTooltip:AddLine(line, 0.82, 0.82, 0.88, true)
			end
		end
		GameTooltip:Show()
	end)
	frame:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
end

-------------------------------------------------------------------------------
-- Widget factories
-------------------------------------------------------------------------------

local function SkillNode(parent, size, file, kind)
	local node = CreateFrame(kind or "Button", nil, parent)
	node:SetSize(size, size)
	node.icon, node.iconRing = ActionSkillIcon(node, file, size - 8)
	node.icon:SetPoint("CENTER")
	if Polestar and kind == "Frame" and Skin.IsGlyph(file) then
        node.surface = Skin.Panel(node)
    else
        Card(node, "control")
    end
	if not kind then
		local hover = node:CreateTexture(nil, "HIGHLIGHT")
		hover:SetAllPoints(node)
		Skin.Paint(hover, C.hover, "SetColorTexture")
		local pushed = node:CreateTexture(nil, "OVERLAY")
		pushed:SetAllPoints(node)
		Skin.Paint(pushed, C.selected, "SetColorTexture")
		node:SetPushedTexture(pushed)
	end
	return node
end

-- The art and label share the button's full hit area.
local function SkillAction(parent, label, width, onClick)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(width, 24)
	button:SetHitRectInsets(0, 0, 0, 0)
	Card(button, "control")
	local tile = SkillNode(button, 24, actionIconFor(label), "Frame")
	button.actionIcon, button.actionRing, button.actionTile = tile.icon, tile.iconRing, tile
	button.normalFill = button.surface
	local hover = button:CreateTexture(nil, "HIGHLIGHT")
	hover:SetAllPoints(button)
	Skin.Paint(hover, C.hover, "SetColorTexture")
	local pushed = button:CreateTexture(nil, "OVERLAY")
	pushed:SetAllPoints(button)
	Skin.Paint(pushed, C.selected, "SetColorTexture")
	button:SetPushedTexture(pushed)
	button.label = Text(button, 12, TEXT)
	button.label:SetText(label)
	button.label:SetWordWrap(false)
	if width <= 28 then
		tile:SetPoint("CENTER")
		button.label:Hide()
	else
		tile:SetPoint("LEFT", width >= 70 and 4 or 0, 0)
		button.label:SetPoint("LEFT", tile, "RIGHT", 5, 0)
		button.label:SetPoint("RIGHT", -5, 0)
	end
	function button:FitSkillLabel()
		if width <= 28 then return end
		local available = self:GetWidth() - tile:GetWidth() - (width >= 70 and 14 or 10) - (self.labelReserve or 0)
		local fontSize = self.isPrimary and 15 or (self:GetHeight() >= 32 and 13 or 12)
		Skin.Font(self.label, fontSize, "", self.isPrimary)
		while fontSize > 10 and NaturalWidth(self.label) > available do
			fontSize = fontSize - 1
			Skin.Font(self.label, fontSize, "", self.isPrimary)
		end
	end
	local function resize(self, w, h)
		if w < 8 or h < 8 then return end
		local size = math.min(w - 4, h - 4, Polestar and width <= 86 and width > 28 and 18 or 24)
		tile:SetSize(size, size)
		tile.icon:SetSize(size - 4, size - 4)
		tile.iconRing:SetSize(size, size)
		self:FitSkillLabel()
	end
	function button:SetActionIcon(file)
		Skin.SetIcon(self.actionIcon, file)
		self.usesGlyph = Skin.IsGlyph(file)
		showIf(self.actionRing, not self.pageTab)
		tile.surface:SetColorTexture(unpack(self.usesGlyph and C.transparent or C.control))
		tile.surface:SetBorderColor(unpack(self.usesGlyph and C.transparent or C.border))
		if self.usesGlyph then Skin.TintGlyph(self.actionIcon, self.isPrimary and C.onAccent or self.glyphColor) end
	end
	button:SetActionIcon(actionIconFor(label))
	button:SetScript("OnSizeChanged", resize)
	button:SetScript("OnClick", onClick)
	resize(button, width, 24)
	return button
end

function UI:MakeButton(parent, label, width, onClick)
	local button = SkillAction(parent, label, width or 100, onClick)

	button.SetLabel = function(self, text)
		if self.SetText then self:SetText(text) end
		if self.label then self.label:SetText(text) end
		self:FitSkillLabel()
		if self.SetActionIcon then self:SetActionIcon(self.fixedActionIcon or actionIconFor(text)) end
	end

	button.SetActive = function(self, active)
		local fill = self.normalFill
		if self.pageTab then
			Skin.SelectTab(self, active)
			Skin.Paint(self.label, active and C.text or C.textDim, "SetTextColor")
			fill:SetColorTexture(unpack(active and TAB_SELECTION or C.transparent))
			fill:SetBorderColor(0, 0, 0, 0)
			showIf(self.tabLine, active)
		else
			Skin.Paint(self.label, C.text, "SetTextColor")
			fill:SetColorTexture(unpack(active and C.selected or C.control))
			fill:SetBorderColor(unpack(active and C.accentLine or C.border))
		end
		self.actionRing:SetBorderColor(unpack(self.isPrimary and C.onAccent or active and C.accent or Skin.actionBorder))
		self.glyphColor = active and ACTIVE_BAR or C.icon
		if self.usesGlyph then Skin.TintGlyph(self.actionIcon, self.isPrimary and C.onAccent or self.glyphColor) end
	end

	button:SetActive(false)
	return button
end

local function Primary(button)
	button.isPrimary = true
	button.normalFill:SetColorTexture(unpack(C.accent))
	button.normalFill:SetBorderColor(unpack(C.accent))
	Skin.Paint(button.label, C.onAccent, "SetTextColor")
	button:FitSkillLabel()
	button.actionRing:SetBorderColor(unpack(C.onAccent))
	if button.usesGlyph then Skin.TintGlyph(button.actionIcon, C.onAccent) end
end

function UI:MakeEditBox(parent, width, height)
	local box = CreateFrame("EditBox", nil, parent)
	box:SetSize(width, height or 24)
	box:SetAutoFocus(false)
	Skin.Font(box, 13)
	Skin.Paint(box, TEXT, "SetTextColor")
	box:SetTextInsets(8, 8, 0, 0)
	Card(box, "scrim")

	box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	box:SetScript("OnEditFocusGained", function(self)
		Skin.Focus(self, true)
		if not Polestar then SetBorderColor(self, ACCENT[1], ACCENT[2], ACCENT[3], 1) end
	end)
	box:SetScript("OnEditFocusLost", function(self)
		Skin.Focus(self, false)
		if not Polestar then SetBorderColor(self, unpack(C.border)) end
	end)

	return box
end

function UI:ShowActionMenu(title, actions, note)
	local frame = self.actionMenu
	if not frame then
		frame = CreateFrame("Frame", "MacroVaultProActionMenu", self.frame)
		Skin.Floating(frame)
		frame:SetFrameStrata("FULLSCREEN_DIALOG")
		frame:SetPoint("CENTER")
		frame:SetClampedToScreen(true)
		frame:EnableMouse(true)
		StylePane(frame, "sidebar")
		frame.heading = Section(frame, title)
		local close = self:MakeButton(frame, "Close", 26, function() frame:Hide() end)
		close:SetPoint("TOPRIGHT", -10, -7)
		AttachTooltip(close, "Close", {})
		frame.note = Text(frame, 12, MUTED)
		frame.note:SetPoint("TOPLEFT", 13, -47)
		frame.note:SetWidth(328)
		frame.note:SetMaxLines(2)
		frame.buttons = {}
		self.actionMenu = frame
		tinsert(UISpecialFrames, "MacroVaultProActionMenu")
	end
	frame:SetSize(354, 84 + #actions * 33)
	frame.heading:SetText(title)
	frame.note:SetText(note or "")
	for position, action in ipairs(actions) do
		local button = frame.buttons[position]
		if not button then
			button = self:MakeButton(frame, "", 328, function()
				local current = frame.buttons[position].action
				if current.blocked then
					frame.note:SetText(current.blocked)
					return
				end
				frame:Hide()
				GameTooltip:Hide()
				current.run()
			end)
			button:SetPoint("TOPLEFT", 13, -72 - (position - 1) * 33)
			button:SetHeight(29)
			frame.buttons[position] = button
		end
		button.action = action
		button.fixedActionIcon = glyph(action.icon)
		button:SetLabel(action.label)
		button:SetAlpha(action.blocked and 0.55 or 1)
		AttachTooltip(button, action.label, { action.blocked or action.tip })
		button:Show()
	end
	for position = #actions + 1, #frame.buttons do frame.buttons[position]:Hide() end
	GameTooltip:Hide()
	frame:Show()
	frame:Raise()
	return frame
end

-- Read-only scrolling text block. Returns scrollFrame, fontString, setText.
local function ColorMacroCommands(body)
	local escaped = (body or ""):gsub("|", "||")
	escaped = escaped:gsub("^([/#][%a]+)", "|cff45f2c7%1|r")
	return (escaped:gsub("(\n)([/#][%a]+)", "%1|cff45f2c7%2|r"))
end

local function CreateBodyView(parent, fontSize)
	local scroll = CreateFrame("ScrollFrame", nil, parent)
	scroll:SetPoint("TOPLEFT", 8, -8)
	scroll:SetPoint("BOTTOMRIGHT", -8, 8)
	scroll:EnableMouseWheel(true)

	local child = CreateFrame("Frame", nil, scroll)
	child:SetSize(10, 10)
	scroll:SetScrollChild(child)

	local text = child:CreateFontString(nil, "ARTWORK")
	Skin.Font(text, fontSize or 14)
	text:SetJustifyH("LEFT")
	text:SetJustifyV("TOP")
	text:SetPoint("TOPLEFT", 0, 0)
	text:SetTextColor(TEXT[1], TEXT[2], TEXT[3])

	local function resize()
		local width = math.max((scroll:GetWidth() or 200) - 6, 60)
		child:SetWidth(width)
		text:SetWidth(width - 4)
		local height = text:GetStringHeight() or 0
		child:SetHeight(math.max(height + 8, 1))
	end

	local function scrollBy(_, delta)
		local maxScroll = math.max(0, (child:GetHeight() or 0) - (scroll:GetHeight() or 0))
		local value = scroll:GetVerticalScroll() - (delta or 0) * 40
		scroll:SetVerticalScroll(math.max(0, math.min(maxScroll, value)))
	end

	scroll:SetScript("OnMouseWheel", scrollBy)
	scroll:SetScript("OnSizeChanged", resize)
	child:EnableMouseWheel(true)
	child:SetScript("OnMouseWheel", scrollBy)

	local function setText(value)
		text:SetText(value or "")
		resize()
		scroll:SetVerticalScroll(0)
	end

	return scroll, text, setText
end

-------------------------------------------------------------------------------
-- Scrollable list
-------------------------------------------------------------------------------

function UI:CreateList(parent, rowHeight)
	local list = { rows = {}, items = {}, selectedKey = nil }
	rowHeight = rowHeight or ROW_HEIGHT

	local scroll = CreateFrame("ScrollFrame", nil, parent)
	scroll:SetPoint("TOPLEFT")
	scroll:SetPoint("BOTTOMRIGHT")
	scroll:EnableMouseWheel(true)

	local child = CreateFrame("Frame", nil, scroll)
	child:SetSize(10, 10)
	scroll:SetScrollChild(child)

	local empty = Text(scroll, 12, MUTED, "CENTER")
	empty:SetPoint("CENTER", 0, 0)
	empty:SetWidth(250)
	empty:SetText("Nothing here yet.")
	empty:Hide()

	local function scrollBy(_, delta)
		local maxScroll = math.max(0, (child:GetHeight() or 0) - (scroll:GetHeight() or 0))
		local value = scroll:GetVerticalScroll() - (delta or 0) * rowHeight * 1.5
		scroll:SetVerticalScroll(math.max(0, math.min(maxScroll, value)))
	end

	scroll:SetScript("OnMouseWheel", scrollBy)
	child:EnableMouseWheel(true)
	child:SetScript("OnMouseWheel", scrollBy)
	scroll:SetScript("OnSizeChanged", function(_, width)
		child:SetWidth(math.max(width or 10, 10))
	end)

	function list:SetEmptyText(value)
		empty:SetText(value)
	end

	function list:ResetScroll()
		scroll:SetVerticalScroll(0)
	end

	function list:RevealKey(key)
		for position, item in ipairs(self.items) do
			if item.key == key then
				local top = (position - 1) * rowHeight
				local offset, height = scroll:GetVerticalScroll(), scroll:GetHeight() or 0
				if height <= 0 then return end
				if top < offset then scroll:SetVerticalScroll(top)
				elseif top + rowHeight > offset + height then scroll:SetVerticalScroll(top + rowHeight - height) end
				return
			end
		end
	end

	function list:CreateRow(index)
		local row = CreateFrame("Button", nil, child)
		row:SetHeight(rowHeight - 5)
		row:SetPoint("TOPLEFT", 0, -((index - 1) * rowHeight))
		row:SetPoint("TOPRIGHT", 0, -((index - 1) * rowHeight))
		Card(row, "panel")
		local hit = SkillNode(row, rowHeight - 10, 134400)
		hit:SetPoint("LEFT", 5, 0)
		row.node, row.icon = hit, hit.icon
		row:EnableMouseWheel(true)
		row:SetScript("OnMouseWheel", scrollBy)
		hit:EnableMouseWheel(true)
		hit:SetScript("OnMouseWheel", scrollBy)
		row:SetScript("OnMouseDown", function(_, button)
			if button == "LeftButton" then UI.dragConsumedClick = nil end
		end)
		-- A press starts a possible drag; the tracker decides when the pointer has
		-- actually moved. Waiting for OnDragStart leaves the row dead on a client
		-- that does not raise it for a plain Button.
		hit:SetScript("OnMouseDown", function(_, button)
			if button == "LeftButton" then
				UI.dragConsumedClick = nil
				if row.item and list.onDrag then list.onDrag(row.item) end
			end
		end)

		-- OnDragStart/OnDragStop are the client's own drag events. They are wired
		-- alongside the press tracker so the row drags on either path; both end
		-- in the same drop, which ignores a drag that is already finished.
		if list.onDragStart then
			hit:RegisterForDrag("LeftButton")
			hit:SetScript("OnDragStart", function()
				if row.item then list.onDragStart(row.item) end
			end)
			hit:SetScript("OnDragStop", function() UI:DropDrag() end)
		end
		local function showRowTooltip(self)
			if UI.drag or not row.item then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(row.item.name or row.item.label, 1, 1, 1)
			GameTooltip:AddLine(list.dragHint or (list.onDragStart and "Click to select. Drag the icon to move it.")
				or "Click to preview this template.", 0.82, 0.82, 0.88)
			if list.showPayload and row.item.text then
				GameTooltip:AddLine(row.item.text, 0.76, 0.70, 0.91, true)
			end
			GameTooltip:Show()
		end
		row:SetScript("OnEnter", showRowTooltip)
		row:SetScript("OnLeave", function() GameTooltip:Hide() end)
		hit:SetScript("OnEnter", showRowTooltip)
		hit:SetScript("OnLeave", function() GameTooltip:Hide() end)

		row.name = Text(row, 18, TEXT)
		row.name:SetPoint("LEFT", row.icon, "RIGHT", 10, 8)
		row.name:SetPoint("RIGHT", -12, 8)
		if row.name.SetWordWrap then
			row.name:SetWordWrap(false)
		end

		if list.scopeBadge then
			local badge = CreateFrame("Frame", nil, row)
			badge:SetSize(list.scopeBadgeWidth or 92, 25)
			badge:SetPoint("RIGHT", -14, 0)
			Card(badge, "control")
			row.tag = Text(badge, 14, TEXT, "CENTER")
			row.tag:SetPoint("CENTER")
			row.name:ClearAllPoints()
			row.name:SetPoint("LEFT", row.icon, "RIGHT", 10, 0)
			row.name:SetPoint("RIGHT", badge, "LEFT", -8, 0)
		else
			row.tag = Text(row, 12, MUTED)
			row.tag:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -2)
		end

		if list.onAlternate then
			row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
			hit:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		end
		local function selectRow(_, button)
			if not row.item then return end
			if button == "RightButton" and list.onAlternate then
				if not UI.drag then list.onAlternate(row.item) end
			elseif list.onSelect and not (list.onDragStart and (UI.drag or UI.dragConsumedClick)) then
				list.onSelect(row.item)
			end
		end
		row:SetScript("OnClick", selectRow)
		hit:SetScript("OnClick", selectRow)

		return row
	end

	function list:ApplySelection()
		for _, row in ipairs(self.rows) do
			local active = row.item ~= nil and row.item.key == self.selectedKey
			local surface = row.node.surface
			row.node.iconRing:SetBorderColor(unpack(active and C.accent or Skin.actionBorder))
			if active then
				SetBorderColor(row.node, ACCENT[1], ACCENT[2], ACCENT[3], 1)
				SetBorderColor(row, ACCENT[1], ACCENT[2], ACCENT[3], 1)
				if row.surface then row.surface:SetColorTexture(unpack(C.selected)) end
				if surface then surface:SetColorTexture(unpack(C.selected)) end
			else
				SetBorderColor(row.node, unpack(C.border))
				SetBorderColor(row, unpack(C.border))
				if row.surface then row.surface:SetColorTexture(unpack(C.panel)) end
				if surface then surface:SetColorTexture(unpack(C.control)) end
			end
		end
	end

	function list:SetSelected(key)
		self.selectedKey = key
		self:ApplySelection()
	end

	function list:SetItems(items, render, onSelect, onDrag, onDragStart)
		local offset = scroll:GetVerticalScroll()
		self.items = items
		self.render = render
		self.onSelect = onSelect
		self.onDrag = onDrag
		self.onDragStart = onDragStart

		local count = #items
		for i = 1, count do
			local row = self.rows[i]
			if not row then
				row = self:CreateRow(i)
				self.rows[i] = row
			end
			row.item = items[i]
			row:Show()
			if render then render(row, items[i]) end
		end

		for i = count + 1, #self.rows do
			self.rows[i].item = nil
			self.rows[i]:Hide()
		end

		child:SetHeight(math.max(count * rowHeight + 2, 1))
		showIf(empty, count == 0)
		scroll:SetVerticalScroll(math.min(offset, math.max(0, child:GetHeight() - scroll:GetHeight())))
		self:ApplySelection()
	end

	return list
end

-------------------------------------------------------------------------------
-- Window construction
-------------------------------------------------------------------------------

function UI:Build()
	if self.frame then return end

	if not self.libraryScope then
		self.libraryScope = Preference("perCharacter") and "char" or "account"
	end
	if not self.editorScope then
		self.editorScope = Preference("perCharacter") and "char" or "account"
	end

	-- The shell and tab rail share Aurora across all eight views.
	local frame = Skin.Window("MacroVaultProFrame", WIDTH, HEIGHT, "Macro Vault Pro", BAND_HEIGHT)
	self.frame = frame
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		MV:SavePosition()
	end)
	frame:HookScript("OnHide", function()
		self:CancelMacroDelete()
		self:CancelDrag()
		self.sheetPlacement = nil
		if self.actionMenu then self.actionMenu:Hide() end
		if self.navigation then self.navigation:Hide() end
		if self.makerShare then self.makerShare:Hide() end
		if self.makerActionEditor then self.makerActionEditor:Hide() end
		if self.makerCycleSettings then self.makerCycleSettings:Hide() end
		if self.gseExchange then self.gseExchange:Hide() end
		if self.makerBlockDialog then self.makerBlockDialog:Hide() end
		if self.makerDraftDialog then self.makerDraftDialog:Hide() end
		if self.makerVersions then self.makerVersions:Hide() end
		if not (self.makerPickupGrid and self.makerPickupGrid.returnToMaker) then
			if self.makerCondPopup then self.makerCondPopup:Hide() end
			if self.makerPickupGrid then self.makerPickupGrid:Hide() end
			self.makerCondStep = nil
		end
	end)

	tinsert(UISpecialFrames, "MacroVaultProFrame")
	self:ApplyPosition()

	self.tabs = {}
	local go = self:MakeButton(frame, "Go to tab", 111, function() self:OpenNavigation() end)
	go:SetPoint("TOPRIGHT", -50, -15)
	go:SetActionIcon(glyph("search"))
	AttachTooltip(go, "Go to tab", { "Search by tab or task. Also opens with /mvpro go." }, "ANCHOR_LEFT")
	self.navigationButton = go
    if ForeverPixels and Polestar then
        local hub = Polestar.Widgets.Button(frame, "Forever Pixels", function()
            frame:Hide()
            ForeverPixels.Open(ADDON_NAME)
        end, { width = 125 })
        hub:SetPoint("RIGHT", go, "LEFT", -10, 0)
    end
	local rail = CreateFrame("Frame", nil, frame)
	rail:SetPoint("TOPLEFT", 1, -MAST_HEIGHT)
	rail:SetPoint("TOPRIGHT", -1, -MAST_HEIGHT)
	rail:SetHeight(RAIL_HEIGHT)
	Paint(rail, C.sidebar)
	Skin.BandRule(Divider(rail, false))
	local heading = CreateFrame("Frame", nil, frame)
	heading:SetPoint("TOPLEFT", 1, -BAND_HEIGHT)
	heading:SetPoint("TOPRIGHT", -1, -BAND_HEIGHT)
	heading:SetHeight(CONTENT_TOP - BAND_HEIGHT - 3)
	Paint(heading, C.panel)
	local previous
	local tabWidth = (WIDTH - 24) / #TABS
	for _, tab in ipairs(TABS) do
		local id = tab.id
		local button = self:MakeButton(rail, id == "skills" and "Skills" or TAB_NAMES[id], tabWidth,
			function() self:SwitchTab(id) end)
		button.pageTab = true
		button:SetHeight(RAIL_HEIGHT - 1)
		Skin.Font(button.label, 13, "", true)
		button.actionTile:SetSize(20, 20)
		button.actionIcon:SetSize(17, 17)
		button.actionTile.surface:SetColorTexture(0, 0, 0, 0)
		button.actionTile.surface:SetBorderColor(0, 0, 0, 0)
		button.actionRing:Hide()
		button.label:ClearAllPoints()
		button.label:SetPoint("CENTER", 12, 0)
		button.actionTile:ClearAllPoints()
		button.actionTile:SetPoint("RIGHT", button.label, "LEFT", -2, 0)
		button.tabLine = Divider(button, false)
		button.tabLine:SetDrawLayer("OVERLAY", 1)
		button.tabLine:SetHeight(2)
		Skin.Paint(button.tabLine, ACTIVE_BAR, "SetColorTexture")
		button:SetActive(false)
		button.fixedActionIcon = glyph(tab.icon)
		button:SetActionIcon(button.fixedActionIcon)
		if previous then button:SetPoint("LEFT", previous, "RIGHT", 0, 0)
		else button:SetPoint("TOPLEFT", 11, 0) end
		self.tabs[tab.id] = button
		previous = button
	end

	local search = self:MakeEditBox(frame, 220, 24)
	search:SetPoint("RIGHT", heading, "RIGHT", -132, 0)
	search:SetTextInsets(9, 30, 0, 0)
	local clearSearch = self:MakeButton(search, "x", 22, function()
		search:SetText("")
		search:SetFocus()
	end)
	clearSearch:SetPoint("RIGHT", -1, 0)
	clearSearch:Hide()
	self.clearSearch = clearSearch
	local placeholder = Text(search, 14, MUTED)
	placeholder:SetPoint("LEFT", 9, 0)
	self.searchPlaceholder = placeholder
	self.tabSearch = {}
	search:SetScript("OnTextChanged", function(self)
		showIf(placeholder, (self:GetText() or "") == "")
		showIf(clearSearch, (self:GetText() or "") ~= "")
		if UI.restoringSearch or not UI.activeTab then return end
		UI.tabSearch[UI.activeTab] = self:GetText() or ""
		local list = UI[SEARCH_LISTS[UI.activeTab]]
		if list then list:ResetScroll() end
		UI:Refresh()
		if list and UI.activeTab == "macros" then list:RevealKey(UI.selectedMacroIndex) end
	end)
	search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	search:SetScript("OnEscapePressed", function(self)
		self:SetText("")
		self:ClearFocus()
	end)
	self.search = search
	self.searchHosts = {}

	local pageTitle = Text(heading, 26, TEXT)
	pageTitle:SetPoint("TOPLEFT", 20, -9)
	local pageDescription = Text(heading, 13, MUTED)
	pageDescription:SetPoint("TOPLEFT", pageTitle, "BOTTOMLEFT", 0, -4)
	Divider(heading, false)
	self.pageHeading, self.pageTitle, self.pageDescription = heading, pageTitle, pageDescription
	local guideToggle = self:MakeButton(frame, "Hide guide", 108, function()
		MacroVaultProDB = MacroVaultProDB or {}
		SetPreference("hideGuide", self.guide:IsShown())
		self:UpdateGuide()
	end)
	guideToggle:SetPoint("RIGHT", heading, "RIGHT", -12, 0)
	self.guideToggle = guideToggle

	local guide = CreateFrame("Frame", nil, frame)
	guide:SetPoint("TOPLEFT", 12, -CONTENT_TOP)
	guide:SetPoint("TOPRIGHT", -12, -CONTENT_TOP)
	guide:SetHeight(52)
	StylePane(guide)
	self.guide = guide
	self.guideSteps = {}
	local columnWidth = (WIDTH - 24) / 3
	for index = 1, 3 do
		local heading = Text(guide, 12, ACCENT)
		heading:SetPoint("TOPLEFT", 10 + (index - 1) * columnWidth, -7)
		local instruction = Text(guide, 11, TEXT)
		instruction:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -4)
		instruction:SetWidth(columnWidth - 20)
		self.guideSteps[index] = { heading = heading, instruction = instruction }
	end

	self.panels = {}
	for _, tab in ipairs(TABS) do
		local panel = CreateFrame("Frame", nil, frame)
		panel:SetPoint("TOPLEFT", 12, -192)
		-- 48, not 34: a two-line status at the bottom of the window reaches y=43,
		-- so the panes stop above it instead of being written over.
		panel:SetPoint("BOTTOMRIGHT", -12, 48)
		panel:Hide()
		self.panels[tab.id] = panel
	end

	self:BuildWelcomePanel(self.panels.welcome)
	self:BuildMacrosPanel(self.panels.macros)
	-- Guarded like the tab's own work: a mistake building one panel must not leave
	-- the window half-built, because Build() never runs a second time.
	local madeMaker, makerError = pcall(self.BuildMakerPanel, self, self.panels.maker)
	if not madeMaker then
		self.makerBroken = tostring(makerError)
		MV:LogError("maker panel: " .. tostring(makerError))
	end
	self:BuildToolsPanel(self.panels.tools)
	self:BuildLibraryPanel(self.panels.library)
	self:BuildEditorPanel(self.panels.editor)
	self.editorBaseline = editorDraftKey(self)
	self:UpdateEditorDraftIndicator()
	self:BuildSheetPanel(self.panels.sheet)
	self:BuildMacroSkills(self.panels.skills)

	local foot = CreateFrame("Frame", nil, frame)
	foot:SetPoint("BOTTOMLEFT", 1, 1)
	foot:SetPoint("BOTTOMRIGHT", -1, 1)
	foot:SetHeight(26)
	Paint(foot, C.footer)
	Divider(foot, true)

	local status = Text(foot, 13, MUTED)
	status:SetPoint("BOTTOMLEFT", 23, 6)
	status:SetWidth(WIDTH - 183)
	status:SetMaxLines(2)
	self.status = status
	local statusMark = foot:CreateTexture(nil, "ARTWORK")
	statusMark:SetSize(3, 14)
	statusMark:SetPoint("LEFT", status, "LEFT", -9, 0)
	statusMark:Hide()
	self.statusMark = statusMark
	local statusGlow = foot:CreateTexture(nil, "ARTWORK", nil, -1)
	statusGlow:SetPoint("BOTTOMLEFT", 11, 3)
	statusGlow:SetSize(WIDTH - 162, 33)
	statusGlow:Hide()
	self.statusGlow = statusGlow
	self:BuildPickupHint()

	local footer = Text(foot, 10, MUTED, "RIGHT")
	footer:SetPoint("BOTTOMRIGHT", -13, 7)
	footer:SetText("v" .. MV.VERSION .. "  |  /mvpro")

	local skipWelcome = Preference("welcomeHidden")
	self:SwitchTab(skipWelcome and self:LastWorkTab() or "welcome")
end

function UI:UpdateGuide()
	local hidden = Preference("hideGuide")
	local welcome = self.activeTab == "welcome"
	showIf(self.guide, not hidden and not welcome)
	showIf(self.guideToggle, not welcome)
	self.guideToggle:SetLabel(hidden and "Show guide" or "Hide guide")
	for id, panel in pairs(self.panels) do
		panel:ClearAllPoints()
		local top = id == "welcome" and BAND_HEIGHT + 13 or CONTENT_TOP
		if not hidden and id ~= "welcome" then top = top + 60 end
		panel:SetPoint("TOPLEFT", 12, -top)
		local hasFooter = id == "maker" or id == "editor" or id == "library" or id == "tools" or id == "sheet"
		panel:SetPoint("BOTTOMRIGHT", -12, hasFooter and 76 or 48)
	end
end

function UI:FitWindow()
	if not (UIParent.GetWidth and UIParent.GetHeight) then return end
	local width, height = UIParent:GetWidth(), UIParent:GetHeight()
	if width and width > 20 and height and height > 20 then
		self.frame:SetScale(math.min(Polestar and tonumber(Polestar.Get("ui.scale")) or 1, (width - 20) / WIDTH, (height - 20) / self.frame:GetHeight()))
	end
end

function UI:ApplyPosition()
	local frame = self.frame
	if not frame then return end

	local position = MacroVaultProDB and MacroVaultProDB.position
	frame:ClearAllPoints()
	if position and position.point then
		frame:SetPoint(position.point, UIParent, position.relPoint or position.point, position.x or 0, position.y or 0)
	else
		frame:SetPoint("CENTER")
	end
end

function UI:LastWorkTab()
	local tab = MacroVaultProDB and MacroVaultProDB.tab
	return tab ~= "welcome" and self.panels[tab] and tab or "macros"
end

function UI:Show(tab)
	self:Build()
	if self.makerPickupGrid and self.makerPickupGrid.returnToMaker then self.makerPickupGrid:Hide() end
	if not self.frame:IsShown() then
		self.frame:Show()
	end
	if not tab then
		tab = self.activeTab
		if tab == "welcome" and Preference("welcomeHidden") then
			tab = self:LastWorkTab()
		end
	end
	self:SwitchTab(tab or "welcome")
end

function UI:OpenNavigation()
	if self.actionMenu then self.actionMenu:Hide() end
	if self.makerDraftDialog then self.makerDraftDialog:Hide() end
	if self.makerShare then self.makerShare:Hide() end
	if self.makerBlockDialog then self.makerBlockDialog:Hide() end
	self:CancelDrag()
	local nav = self.navigation
	if not nav then
		nav = CreateFrame("Frame", "MacroVaultProNavigation", self.frame)
		Skin.Floating(nav)
		nav:SetSize(388, 455)
		nav:SetPoint("CENTER")
		nav:SetFrameStrata("FULLSCREEN_DIALOG")
		nav:SetClampedToScreen(true)
		nav:EnableMouse(true)
		StylePane(nav, "sidebar")
		Section(nav, "Go to tab")
		local close = self:MakeButton(nav, "Close", 26, function() nav:Hide() end)
		close:SetPoint("TOPRIGHT", -10, -7)
		local input = self:MakeEditBox(nav, 360, 29)
		input:SetPoint("TOPLEFT", 14, -47)
		nav.input = input
		local placeholder = Text(input, 13, MUTED)
		placeholder:SetPoint("LEFT", 8, 0)
		placeholder:SetText("Find by tab name or task")
		nav.placeholder = placeholder
		local host = CreateFrame("Frame", nil, nav)
		host:SetPoint("TOPLEFT", 14, -85)
		host:SetPoint("BOTTOMRIGHT", -14, 14)
		nav.list = self:CreateList(host, 43)
		nav.list:SetEmptyText("No tabs match. Try a tab name or task.")
		nav.list.dragHint = "Click to open this tab."
		input:SetScript("OnTextChanged", function() self:RefreshNavigation() end)
		input:SetScript("OnEnterPressed", function()
			local first = nav.list.items[1]
			if first then nav.list.onSelect(first) end
		end)
		input:SetScript("OnEscapePressed", function() nav:Hide() end)
		nav:SetScript("OnHide", function()
			input:ClearFocus()
			if nav.previousFocus and self.frame:IsShown() and nav.previousFocus:IsShown() then
				nav.previousFocus:SetFocus()
			end
			nav.previousFocus = nil
		end)
		tinsert(UISpecialFrames, "MacroVaultProNavigation")
		self.navigation = nav
	end
	if nav:IsShown() and nav.input:HasFocus() then return end
	nav.previousFocus = self.search:HasFocus() and self.search or nil
	if self.activeTab == "editor" then
		for _, field in ipairs({ self.editorName, self.editorIcon, self.editorBody }) do
			if field:HasFocus() then nav.previousFocus = field; break end
		end
	end
	nav.input:SetText("")
	self:RefreshNavigation()
	nav:Show()
	nav:Raise()
	nav.input:SetFocus()
end

function UI:RefreshNavigation()
	local nav = self.navigation
	local term = MV.trim(nav.input:GetText()):lower()
	showIf(nav.placeholder, term == "")
	local items = {}
	for _, tab in ipairs(TABS) do
		local name = TAB_NAMES[tab.id]
		if matches(name .. " " .. tab.terms, term) then
			items[#items + 1] = { key = tab.id, name = name, icon = glyph(tab.icon) }
		end
	end
	nav.list:ResetScroll()
	nav.list:SetItems(items, function(row, item)
		row.name:SetText(item.name)
		Skin.SetIcon(row.icon, item.icon)
		row.tag:SetPoint("RIGHT", row, "RIGHT", -12, 0)
		row.tag:SetText(item.key == self.activeTab and "Current tab" or TAB_DESCRIPTIONS[item.key] or "Getting started")
		row.tag:SetWordWrap(false)
	end, function(item)
		nav.previousFocus = nil
		nav:Hide()
		self:SwitchTab(item.key)
	end)
	nav.list:SetSelected(self.activeTab)
end

function UI:BuildWelcomePanel(panel)
	local hero = CreateFrame("Frame", nil, panel)
	hero:SetPoint("TOPLEFT", 12, -12)
	hero:SetPoint("BOTTOMLEFT", 12, 12)
	hero:SetWidth(377)
	Card(hero, "sky")

	local artwork = hero:CreateTexture(nil, "ARTWORK")
	artwork:SetTexture(ForeverPixels and ForeverPixels.logo or "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\welcome-logo.tga")
	artwork:SetSize(316, 316)
	artwork:SetPoint("CENTER", 0, 16)
    if Polestar and ForeverPixels then
        artwork:SetTexture(Polestar.Theme.Media("emblem"))
        artwork:SetSize(160, 160)
        artwork:SetPoint("CENTER", 0, 43)
        local wordmark = hero:CreateTexture(nil, "ARTWORK")
        wordmark:SetTexture(Polestar.Theme.Media("wordmark"))
        wordmark:SetSize(256, 32)
        wordmark:SetPoint("CENTER", 0, -53)
    end


	local checkbox = CreateFrame("CheckButton", nil, hero)
	checkbox:SetPoint("BOTTOM", hero, "BOTTOM", -103, 28)
	checkbox:SetSize(18, 18)
	Card(checkbox, "scrim")
	local check = checkbox:CreateTexture(nil, "ARTWORK")
	Skin.SetIcon(check, glyph("check"))
	Skin.TintGlyph(check, C.accent)
	check:SetAllPoints()
	checkbox:SetCheckedTexture(check)
	local labelButton = CreateFrame("Button", nil, hero)
	labelButton:SetPoint("LEFT", checkbox, "RIGHT", 0, 0)
	labelButton:SetHeight(28)
	local checkLabel = Text(labelButton, 14, TEXT)
	checkLabel:SetPoint("LEFT", 5, 0)
	checkLabel:SetText("Skip Welcome on startup")
	labelButton:SetWidth(checkLabel:GetStringWidth() + 10)
	local function saveWelcomePreference()
		MacroVaultProDB = MacroVaultProDB or {}
		SetPreference("welcomeHidden", not not checkbox:GetChecked())
	end
	checkbox:SetScript("OnClick", saveWelcomePreference)
	labelButton:SetScript("OnClick", function()
		checkbox:SetChecked(not checkbox:GetChecked())
		saveWelcomePreference()
	end)
	self.welcomeCheckbox = checkbox

	local frame = self.frame
	local dismiss = self:MakeButton(frame, "X", 28, function() frame:Hide() end)
	dismiss:SetPoint("TOPRIGHT", -16, -14)
	dismiss:SetHeight(28)
	AttachTooltip(dismiss, "Close", {})
	frame.close, frame.welcomeClose = dismiss, dismiss

	local walkthrough = CreateFrame("Frame", nil, panel)
	walkthrough:SetPoint("TOPLEFT", hero, "TOPRIGHT", 20, -4)
	walkthrough:SetPoint("BOTTOMRIGHT", -12, 12)
	local title = Text(walkthrough, 26, TEXT)
	title:SetPoint("TOPLEFT", 4, -6)
	title:SetText("Welcome to the Vault")
	local intro = Text(walkthrough, 15, MUTED)
	intro:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -5)
	intro:SetText("Choose a preset or build a macro for your action bar.")

	local function link(tab, label, description)
		local button = CreateFrame("Button", nil, walkthrough)
		button:SetHeight(69)
		button:SetHitRectInsets(0, 0, 0, 0)
		Card(button, "control")
		local icon = ActionSkillIcon(button, self.tabs[tab].fixedActionIcon, 24)
		icon:SetPoint("LEFT", 19, 0)
		Skin.TintGlyph(icon, C.accent)
		local highlight = button:CreateTexture(nil, "HIGHLIGHT")
		highlight:SetAllPoints(button)
		Skin.Paint(highlight, C.hover, "SetColorTexture")
		local heading = Text(button, 19, TEXT)
		heading:SetPoint("TOPLEFT", 64, -12)
		local detail = Text(button, 14, MUTED)
		detail:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -4)
		detail:SetPoint("RIGHT", button, "RIGHT", -14, 0)
		heading:SetText(label)
		detail:SetText(description)
		button:SetScript("OnClick", function() self:SwitchTab(tab) end)
		return button
	end

	local steps = {
		{ "library", "Start with a class preset", "Choose a preset in Library, read when to use it, then click Create & pick up." },
		{ "maker", "Build a macro in Maker", "Add spells and macros to the tree. Set conditions, check the preview, then click Build macro." },
		{ "macros", "Put your macro on the action bar", "When the macro is on your cursor, click an empty bar slot. To pick it up again, open My macros." },
	}
	for index, step in ipairs(steps) do
		local button = link(step[1], step[2], step[3])
		local top = -69 - (index - 1) * 79
		button:SetPoint("TOPLEFT", 3, top)
		button:SetPoint("TOPRIGHT", -3, top)
	end

	local shortcutRule = Divider(walkthrough, true, 3)
	shortcutRule:ClearAllPoints()
	shortcutRule:SetPoint("TOPLEFT", 3, -305)
	shortcutRule:SetPoint("TOPRIGHT", -3, -305)
	local shortcuts = {
		{ "editor", "Editor", "Write or edit macro text." },
		{ "sheet", "Sheet", "Arrange your macros in a grid." },
		{ "tools", "Tools", "Open WoW's macro and debugging tools." },
		{ "skills", "Skills", "Learn syntax with class examples." },
	}
	local shortcutWidth = 98
	for index, shortcut in ipairs(shortcuts) do
		local id = shortcut[1]
		local button = self:MakeButton(walkthrough, shortcut[2], shortcutWidth, function() self:SwitchTab(id) end)
		button:SetActionIcon(self.tabs[id].fixedActionIcon)
		button:SetHeight(32)
		button:SetPoint("TOPLEFT", 3 + (index - 1) * (shortcutWidth + 8), -319)
		AttachTooltip(button, shortcut[2], { shortcut[3] })
	end
end

function UI:ShowWelcome(force)
	local hidden = Preference("welcomeHidden")
	if not force and (hidden or self.welcomeShown or (self.frame and self.frame:IsShown())) then return end
	self.welcomeShown = true
	self:Show("welcome")
	self.frame:Raise()
end

-------------------------------------------------------------------------------
-- Error log window: read-only text, Copy selects it for Ctrl+C
-------------------------------------------------------------------------------

local ERROR_WIDTH, ERROR_HEIGHT = 470, 380

function UI:BuildErrorWindow()
	if self.errorFrame then return self.errorFrame end

	local frame = CreateFrame("Frame", "MacroVaultProErrorsFrame", UIParent)
	Skin.Floating(frame)
	frame:SetSize(ERROR_WIDTH, ERROR_HEIGHT)
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	frame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
	end)
	frame:Hide()

	Skin.Panel(frame, nil, nil, "window", C.bg):SetColorTexture(unpack(C.bg))
	if type(UISpecialFrames) == "table" then
		tinsert(UISpecialFrames, "MacroVaultProErrorsFrame")
	end

	local title = Text(frame, 16, ACCENT)
	title:SetPoint("TOPLEFT", 14, -10)
	title:SetText("Error log")

	local summary = Text(frame, 11, MUTED)
	summary:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 1, -3)
	summary:SetWidth(340)
	summary:SetText("")

	local close = self:MakeButton(frame, "X", 24, function() frame:Hide() end)
	close:SetPoint("TOPRIGHT", -8, -8)

	local body = CreateFrame("Frame", nil, frame)
	body:SetPoint("TOPLEFT", 6, -46)
	body:SetPoint("BOTTOMRIGHT", -6, 46)
	local _, bodyText, setBody = CreateBodyView(body)

	local copy = self:MakeButton(frame, "Copy", 84, function() self:CopyErrorLog() end)
	copy:SetPoint("BOTTOMLEFT", 12, 12)

	local clear = self:MakeButton(frame, "Clear log", 105, function()
		if self.confirmClearLog then
			MV:ClearErrors()
		else
			self.confirmClearLog = true
			self.errorClearButton:SetLabel("Clear log?")
			self.errorHint:SetText("Click again to clear the log.")
		end
	end)
	clear:SetPoint("LEFT", copy, "RIGHT", 8, 0)
	self.errorClearButton = clear

	local hint = Text(frame, 10, MUTED)
	hint:SetPoint("LEFT", clear, "RIGHT", 10, 0)
	hint:SetWidth(166)
	hint:SetText("Copy selects the log - Ctrl+C")

	local done = self:MakeButton(frame, "Close", 76, function() frame:Hide() end)
	done:SetPoint("BOTTOMRIGHT", -12, 12)

	-- There is no clipboard API, so Copy puts the whole log in this focusable box
	-- and selects it; the player's Ctrl+C then copies the selection. The visible
	-- text above stays a FontString, so the window really is read-only.
	local box = CreateFrame("EditBox", nil, frame)
	box:SetMultiLine(true)
	box:SetAutoFocus(false)
	Skin.Font(box, 12, "")
	box:SetTextInsets(0, 0, 0, 0)
	box:SetSize(1, 1)
	box:SetPoint("BOTTOMLEFT", 10, 10)
	box:SetAlpha(0)
	box:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
	end)

	frame:SetScript("OnHide", function()
		box:ClearFocus()
		self.confirmClearLog = nil
	end)

	self.errorFrame = frame
	self.errorSetText = setBody
	self.errorBodyText = bodyText
	self.errorSummary = summary
	self.errorHint = hint
	self.errorBox = box
	return frame
end

function UI:ShowErrorLog(text, summary)
	local frame = self:BuildErrorWindow()
	self.errorText = tostring(text or "")
	self.errorSummary:SetText(tostring(summary or ""))
	self.confirmClearLog = nil
	self.errorClearButton:SetLabel("Clear log")
	self.errorHint:SetText("Copy selects the log - Ctrl+C")
	self.errorBox:ClearFocus()
	self.errorSetText(self.errorText)
	frame:Show()
	frame:Raise()
end

function UI:CopyErrorLog()
	local box = self.errorBox
	if not box then return end
	self.confirmClearLog = nil
	self.errorClearButton:SetLabel("Clear log")
	box:SetText(self.errorText or "")
	box:SetFocus()
	box:HighlightText()
	self.errorHint:SetText("Selected - press Ctrl+C to copy")
end

-- Each output has its own cooldown. A commit or refusal can interrupt a
-- navigation or pickup cue so a fast drop still gets its confirmation.
local function canPlayCue(previous, effect, now, preview)
	return preview or not previous or effect.priority > previous.priority
		or now - previous.time >= FEEDBACK_INTERVAL
end

function UI:StopFeedbackSound()
	local audio = self.feedbackAudio
	if audio and audio.handle and type(StopSound) == "function" then
		pcall(StopSound, audio.handle)
		audio.handle = nil
	end
end

function UI:PlayFeedbackSound(effect, now, preview)
	if not canPlayCue(self.feedbackAudio, effect, now, preview) then return end
	if type(PlaySound) ~= "function" then return "unavailable" end
	local sound = (SOUNDKIT and SOUNDKIT[effect.sound]) or effect.soundID
	local ok, accepted, handle = pcall(PlaySound, sound, "SFX")
	if not ok or not accepted then return "inactive" end
	local previous = self.feedbackAudio
	if previous and previous.handle ~= handle and now - previous.time < 0.25 then
		self:StopFeedbackSound()
	end
	self.feedbackAudio = { time = now, priority = effect.priority, handle = handle }
	if preview and handle and C_Sound and type(C_Sound.IsPlaying) == "function" then
		local checked, playing = pcall(C_Sound.IsPlaying, handle)
		if checked and playing then return "playing" end
	end
	return "started"
end

function UI:StopFeedbackRumble()
	local pulse = self.feedbackPulse
	if not pulse or not pulse.motor then return end
	local motor = pulse.motor
	pulse.motor = nil
	pcall(motor, "Low", 0)
end

function UI:PlayFeedbackRumble(effect, now, preview)
	if not effect.strength or not canPlayCue(self.feedbackPulse, effect, now, preview) then return end
	local pad = C_GamePad
	if not (pad and type(pad.SetVibration) == "function" and type(pad.IsEnabled) == "function"
		and C_Timer and C_Timer.After) then return "unavailable" end
	if type(pad.GetAllDeviceIDs) == "function" then
		local ok, ids = pcall(pad.GetAllDeviceIDs)
		if ok and type(ids) == "table" and next(ids) == nil then return "noDevice" end
	end
	local checked, enabled = pcall(pad.IsEnabled)
	if not checked or not enabled then return "disabled" end
	local ok, accepted = pcall(pad.SetVibration, "Low", effect.strength)
	if not ok or accepted == false then return "unavailable" end

	local pulse = { time = now, priority = effect.priority, motor = pad.SetVibration }
	self.feedbackPulse = pulse
	C_Timer.After(effect.duration, function()
		if self.feedbackPulse == pulse then self:StopFeedbackRumble() end
	end)
	return "sent"
end

function UI:Feedback(cue, preview)
	local effect = FEEDBACK[cue]
	local db = MacroVaultProDB
	local windowOpen = (self.frame and self.frame:IsShown())
		or (self.makerPickupGrid and self.makerPickupGrid:IsShown())
	if not effect or not db or not windowOpen then return end
	local now = GetTime and GetTime()
	if not now then return end
	local sound, rumble = "off", "off"
	if Preference("feedbackSound") and preview ~= "rumble" then sound = self:PlayFeedbackSound(effect, now, preview) end
	if Preference("feedbackRumble") and preview ~= "sound" then rumble = self:PlayFeedbackRumble(effect, now, preview) end
	return sound, rumble
end

function UI:PreviewFeedback(channel)
	local sound, rumble = self:Feedback("success", channel)
	local result = channel == "sound" and sound or rumble
	local label = channel == "sound" and "Sound" or "Rumble"
	self:SetStatus(("%s: %s."):format(label, FEEDBACK_OUTCOMES[result] or "unavailable"))
end

function UI:SetStatus(message, isError, cue)
	if not self.status then return end
	local text = tostring(message or "")
	self.status:SetText(text)
	local effect = FEEDBACK[cue]
	local color = isError and CORAL or (effect and effect.color) or MUTED
	self.status:SetTextColor(color[1], color[2], color[3])
	if self.statusMark then
		self.statusMark:SetColorTexture(color[1], color[2], color[3], 0.92)
		showIf(self.statusMark, text ~= "" and (isError or effect ~= nil))
	end
	local glow = self.statusGlow
	if glow then
		glow:Hide()
		self.statusRevision = (self.statusRevision or 0) + 1
		if text ~= "" and effect and C_Timer and C_Timer.After
			and not (Preference("feedbackReduceMotion") or Skin.ReduceMotion()) then
			local revision = self.statusRevision
			glow:SetColorTexture(color[1], color[2], color[3], 0.20)
			glow:Show()
			C_Timer.After(0.22, function()
				if self.statusRevision == revision then glow:Hide() end
			end)
		end
	end
	if cue then self:Feedback(cue) end
end

local function gamepadBarVisible()
	local bar = GamepadMainActionBarFrame
	return bar and bar:IsVisible()
end

function UI:BuildPickupHint()
	local hint = CreateFrame("Frame", nil, UIParent)
	hint:SetSize(380, 58)
	hint:SetPoint("TOP", 0, -52)
	hint:SetFrameStrata("HIGH")
	hint:EnableMouse(false)
	Card(hint, "control")
	SetBorderColor(hint, ACCENT[1], ACCENT[2], ACCENT[3], 0.85)
	hint.icon = ActionSkillIcon(hint, nil, 30)
	hint.icon:SetPoint("LEFT", 14, 0)
	hint.title = Text(hint, 17, TEXT)
	hint.title:SetPoint("TOPLEFT", 57, -9)
	hint.title:SetPoint("RIGHT", -12, 0)
	hint.instructions = Text(hint, 13, MUTED)
	hint.instructions:SetPoint("TOPLEFT", hint.title, "BOTTOMLEFT", 0, -3)
	hint:Hide()
	self.pickupHint = hint
	-- Forever does not expose CURSOR_UPDATE. OnUpdate runs only while the banner is visible.
	hint:SetScript("OnUpdate", function(frame)
		local ok, kind, index = pcall(GetCursorInfo)
		if not ok or kind ~= "macro" or (type(index) == "number" and index ~= frame.macroIndex) then
			frame:Hide()
		end
	end)
end

function UI:FinishMacroPickup(macro)
	self:SetStatus("")
	self:Feedback("pickup")
	self.frame:Hide()
	local hint = self.pickupHint
	local ok, kind, index = pcall(GetCursorInfo)
	if hint and macro and ok and kind == "macro" and (type(index) ~= "number" or index == macro.index) then
		hint.macroIndex = macro.index
		hint.icon:SetTexture(macro.icon or 134400)
		hint.title:SetText(macro.name .. " on your cursor")
		hint.instructions:SetText(gamepadBarVisible()
			and "Click an empty slot in the LT group to place it."
			or "Click an empty action-bar slot to place it.")
		hint:Show()
	end
end

function UI:SwitchTab(id)
	if not self.frame or not self.panels[id] then return end

	local entered = self.activeTab ~= id
	if entered then
		if self.activeTab then
			self:SetStatus("")
			self:Feedback("select")
		end
		self:CancelDrag()
		self:CancelMacroDelete()
		self.sheetPlacement = nil
		self.makerInsertPosition = nil
		self.makerReviewStep = nil
		if self.actionMenu then self.actionMenu:Hide() end
		if self.navigation then self.navigation:Hide() end
	end
	self.activeTab = id
	local welcome = id == "welcome"
	self.frame:SetHeight(welcome and WELCOME_HEIGHT or HEIGHT)
	self:FitWindow()
	self.pageTitle:SetText(TAB_NAMES[id])
	self.pageDescription:SetText(TAB_DESCRIPTIONS[id] or "")
	showIf(self.pageHeading, not welcome)
	if welcome then
		self.welcomeCheckbox:SetChecked(Preference("welcomeHidden") == true)
	end
	self:UpdateGuide()
	for index, step in ipairs(TAB_STEPS[id] or {}) do
		local column = self.guideSteps[index]
		column.heading:SetText(("%d. %s"):format(index, step[1]))
		column.instruction:SetText(step[2])
	end
	for key, panel in pairs(self.panels) do
		showIf(panel, key == id)
	end

	if entered then
		if self.makerCondPopup then self.makerCondPopup:Hide() end
		if self.makerShare then self.makerShare:Hide() end
		if self.makerActionEditor then self.makerActionEditor:Hide() end
		if self.makerCycleSettings then self.makerCycleSettings:Hide() end
		if self.gseExchange then self.gseExchange:Hide() end
		if self.makerBlockDialog then self.makerBlockDialog:Hide() end
		if self.makerDraftDialog then self.makerDraftDialog:Hide() end
		if self.makerVersions then self.makerVersions:Hide() end
		if self.makerPickupGrid then self.makerPickupGrid:Hide() end
		self.makerCondStep = nil
	end

	for key, tab in pairs(self.tabs) do
		tab:SetActive(key == id)
	end

	if self.search then
		local label = SEARCH_LABELS[id]
		self.restoringSearch = true
		self.search:ClearFocus()
		local host = self.searchHosts[id]
		self.search:SetParent(host or self.frame)
		self.search:ClearAllPoints()
		if host then
			self.search:SetPoint("TOPLEFT", host, "TOPLEFT", 12, id == "maker" and -81 or -49)
			self.search:SetWidth(host:GetWidth() - 24)
		else
			self.search:SetPoint("RIGHT", self.pageHeading, "RIGHT", -132, 0)
		end
		self.search:SetText(self.tabSearch[id] or "")
		self.searchPlaceholder:SetText(label or "")
		showIf(self.searchPlaceholder, (self.search:GetText() or "") == "")
		showIf(self.clearSearch, (self.search:GetText() or "") ~= "")
		showIf(self.search, label ~= nil)
		self.restoringSearch = nil
	end
	if MacroVaultProDB and not welcome then MacroVaultProDB.tab = id end

	self:Refresh()
	if id == "maker" and entered and not self.makerBroken then
		local steps = MV:GetMaker().steps
		for index = #steps, 1, -1 do
			if steps[index].kind ~= "macro" then
				self:OpenMakerConditions(index, self.makerRows[index].node)
				break
			end
		end
	end
end

function UI:SearchTerm()
	local box = self.search
	if not box or not box:IsShown() then return "" end
	return (box:GetText() or ""):lower()
end

function UI:Refresh()
	if not self.frame then return end

	-- Macros come and go, so the sheet's own name lookup is rebuilt per refresh.
	self.sheetMacroMap = nil

	if self.activeTab == "macros" then
		self:RefreshMacros()
	elseif self.activeTab == "maker" then
		self:MakerRun("refresh", self.RefreshMaker)
	elseif self.activeTab == "library" then
		self:RefreshLibrary()
	elseif self.activeTab == "sheet" then
		self:RefreshSheet()
	elseif self.activeTab == "editor" and self.syntaxPanel and self.syntaxPanel:IsShown() then
		self:RefreshSyntaxCatalog()
	end
end

-------------------------------------------------------------------------------
-- My macros tab
-------------------------------------------------------------------------------

function UI:BuildMacrosPanel(panel)
	local listPane = CreateFrame("Frame", nil, panel)
	listPane:SetPoint("TOPLEFT")
	listPane:SetPoint("BOTTOMLEFT")
	listPane:SetWidth(346)
	StylePane(listPane, "sidebar")

	Section(listPane, "Saved macros")
	Divider(listPane, false, 12)
	local scopeButtons, previous = {}, nil
	for _, scope in ipairs({ { "all", "All", 48 }, { "account", "Account", 92 }, { "char", "Character", 104 } }) do
		local button = self:MakeButton(listPane, scope[2], scope[3], function() self:SetMacroFilter(scope[1]) end)
		if previous then button:SetPoint("LEFT", previous, "RIGHT", 3, 0)
		else button:SetPoint("TOPLEFT", 12, -81) end
		AttachTooltip(button, scope[1] == "all" and "All macros" or scope[2] .. " macros", {})
		scopeButtons[scope[1]], previous = button, button
	end
	self.macroScopeButtons = scopeButtons
	local sort = self:MakeButton(listPane, "Name", 68, function()
		MacroVaultProDB = MacroVaultProDB or {}
		SetPreference("sortBySlot", not Preference("sortBySlot"))
		self:RefreshMacros()
		self.macroList:RevealKey(self.selectedMacroIndex)
	end)
	sort:SetPoint("LEFT", previous, "RIGHT", 3, 0)
	sort.fixedActionIcon = glyph("sliders")
	AttachTooltip(sort, "Saved macro order", { "Toggle between name order and WoW slot order." })
	self.macroSortButton = sort
	local counts = Text(listPane, 12, MUTED, "LEFT")
	counts:SetPoint("BOTTOMLEFT", 12, 9)
	counts:SetWordWrap(false)
	self.macroListCounts = counts
	self.searchHosts.macros = listPane

	local inner = CreateFrame("Frame", nil, listPane)
	inner:SetPoint("TOPLEFT", 12, -113)
	inner:SetPoint("BOTTOMRIGHT", -12, 30)

	self.macroList = self:CreateList(inner)
	self.macroList.scopeBadge = true
	self.macroList.scopeBadgeWidth = 74
	self.macroList.dragHint = "Click to preview, or drag to your action bar."
	self.macroList:SetEmptyText("No macros match.")

	local detail = CreateFrame("Frame", nil, panel)
	detail:SetPoint("TOPLEFT", listPane, "TOPRIGHT", 12, 0)
	detail:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 0)
	StylePane(detail)

	self:BuildMacroDetail(detail)
end

function UI:BuildMacroDetail(detail)
	local ui = self

	local content = CreateFrame("Frame", nil, detail)
	content:SetAllPoints(detail)
	self.macroContent = content
	Section(content, "Macro details")

	local icon = content:CreateTexture(nil, "ARTWORK")
	icon:SetSize(78, 78)
	icon:SetPoint("TOPLEFT", 16, -55)
	icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	self.macroIcon = icon

	local name = Text(content, 27, TEXT)
	name:SetPoint("TOPLEFT", icon, "TOPRIGHT", 12, -4)
	name:SetWidth(340)
	self.macroName = name

	local meta = Text(content, 14, MUTED)
	meta:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 1, -4)
	meta:SetWidth(340)
	self.macroMeta = meta

	local bodyBox = CreateFrame("Frame", nil, content)
	bodyBox:SetPoint("TOPLEFT", 16, -185)
	bodyBox:SetPoint("TOPRIGHT", -16, -185)
	bodyBox:SetHeight(132)
	Card(bodyBox, "scrim")
	SetBorderColor(bodyBox, unpack(C.border))
	local codeHeading = Text(content, 21, TEXT)
	codeHeading:SetPoint("BOTTOMLEFT", bodyBox, "TOPLEFT", 0, 8)
	codeHeading:SetText("Macro code")
	local bodyLabel = Text(content, 15, MUTED, "RIGHT")
	bodyLabel:SetPoint("BOTTOMRIGHT", bodyBox, "TOPRIGHT", 0, 8)
	self.macroBodyLabel = bodyLabel

	self.macroBodyScroll, self.macroBodyText, self.macroBodySet = CreateBodyView(bodyBox)

	local edit = ui:MakeButton(content, "Edit", 70, function() ui:EditSelected() end)
	edit:SetPoint("BOTTOMLEFT", 16, 14)
	edit:SetHeight(34)

	local duplicate = ui:MakeButton(content, "Duplicate", 102, function() ui:DuplicateSelected() end)
	duplicate:SetPoint("LEFT", edit, "RIGHT", 6, 0)
	duplicate:SetHeight(34)

	local macroUI = ui:MakeButton(content, "Macro UI", 94, function() ui:OpenMacroWindow() end)
	macroUI:SetPoint("LEFT", duplicate, "RIGHT", 6, 0)
	macroUI:SetHeight(34)

	local delete = ui:MakeButton(content, "Delete", 118, function() ui:DeleteSelected() end)
	delete:SetPoint("BOTTOMRIGHT", -16, 14)
	delete:SetHeight(34)
	ui.macroDeleteButton = delete
	local maker = ui:MakeButton(content, "Add to Maker", 156, function() ui:AddSelectedToMaker() end)
	maker:SetPoint("LEFT", macroUI, "RIGHT", 6, 0)
	maker:SetHeight(34)
	local inject = ui:MakeButton(content, "Pick up", 136, function() ui:PickupSelected() end)
	inject:SetPoint("RIGHT", delete, "LEFT", -10, 0)
	inject:SetHeight(34)
	Primary(inject)

	local empty = CreateFrame("Frame", nil, detail)
	empty:SetAllPoints()
	local emptyHeading = Text(empty, 23, TEXT, "CENTER")
	emptyHeading:SetPoint("CENTER", 0, 45)
	self.macroEmptyHeading = emptyHeading
	local emptyText = Text(empty, 15, MUTED, "CENTER")
	emptyText:SetPoint("TOP", emptyHeading, "BOTTOM", 0, -8)
	emptyText:SetWidth(460)
	self.macroEmptyText = emptyText
	local presets = ui:MakeButton(empty, "Browse presets", 164, function() ui:SwitchTab("library") end)
	presets:SetPoint("TOP", emptyText, "BOTTOM", -77, -17)
	presets:SetHeight(36)
	Primary(presets)
	local newMacro = ui:MakeButton(empty, "New macro", 128, function() ui:NewEditor() end)
	newMacro:SetPoint("LEFT", presets, "RIGHT", 10, 0)
	newMacro:SetHeight(36)
	local clear = ui:MakeButton(empty, "Reset filters", 142, function()
		MacroVaultProDB = MacroVaultProDB or {}
		SetPreference("macroFilter", "all")
		ui.search:SetText("")
		ui:RefreshMacros()
	end)
	clear:SetPoint("TOP", emptyText, "BOTTOM", 0, -17)
	clear:SetHeight(36)
	Primary(clear)
	self.macroEmpty, self.macroEmptyPresets, self.macroEmptyNew, self.macroEmptyClear = empty, presets, newMacro, clear
end

function UI:RenderMacroRow(row, macro)
	row.icon:SetTexture(macro.icon or 134400)
	row.name:SetText(macro.name)
	row.tag:SetText(macro.scope == "char" and "Character" or "Account")
	if macro.scope == "char" then
		Skin.Paint(row.tag, ACCENT, "SetTextColor")
	else
		row.tag:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
	end
end

function UI:MacroFilter()
	local filter = Preference("macroFilter")
	if filter == "account" or filter == "char" then return filter end
	return "all"
end

function UI:SetMacroFilter(scope)
	MacroVaultProDB = MacroVaultProDB or {}
	SetPreference("macroFilter", scope)
	self:RefreshMacros()
	self.macroList:RevealKey(self.selectedMacroIndex)
end

function UI:RefreshMacros()
	if not self.macroList then return end

	local term = self.activeTab == "macros" and self:SearchTerm() or (self.tabSearch.macros or ""):lower()
	local scope = self:MacroFilter()
	local bySlot = Preference("sortBySlot")
	for key, button in pairs(self.macroScopeButtons) do button:SetActive(key == scope) end
	self.macroSortButton:SetLabel(bySlot and "Slot" or "Name")
	local items = {}
	local accountCount, characterCount = 0, 0
	for _, macro in ipairs(MV:GetMacros()) do
		if macro.scope == "char" then
			characterCount = characterCount + 1
		else
			accountCount = accountCount + 1
		end
		if (scope == "all" or macro.scope == scope) and matches(macro.name .. " " .. macro.body .. " " .. macro.scope, term) then
			items[#items + 1] = macro
		end
	end

	table.sort(items, function(a, b)
		if bySlot then return a.index < b.index end
		if a.scope ~= b.scope then
			return a.scope == "char"
		end
		local left, right = a.name:lower(), b.name:lower()
		if left == right then return a.index < b.index end
		return left < right
	end)

	local layout = MV:GetLayout()
	if scope ~= "all" or term ~= "" then
		self.macroListCounts:SetText(("%d shown · %d account · %d character"):format(#items, accountCount, characterCount))
	else
		self.macroListCounts:SetText(("%d/%d account   %d/%d character"):format(
			accountCount, layout.accountSlots, characterCount, layout.characterSlots))
	end
	self.macroList:SetItems(
		items,
		function(row, item) self:RenderMacroRow(row, item) end,
		function(item) self:SelectMacro(item.index) end,
		nil,
		function(item) self:DragMacroToBar(item) end
	)
	for _, macro in ipairs(items) do
		if macro.index == self.selectedMacroIndex then
			self:SelectMacro(macro.index)
			return
		end
	end
	self:SelectMacro(items[1] and items[1].index)
end

function UI:SelectMacro(index)
	self.selectedMacroIndex = index
	local macro = MV:GetMacro(index)
	self:ShowMacroDetail(macro)
	if self.macroList then
		self.macroList:SetSelected(index)
	end
end

function UI:ShowSavedMacro(macro)
	self.selectedMacroIndex = macro.index
	self.tabSearch.macros = ""
	local scope = self:MacroFilter()
	if scope ~= "all" and scope ~= macro.scope then SetPreference("macroFilter", "all") end
	self:SwitchTab("macros")
	self.macroList:RevealKey(macro.index)
	self:SetStatus(("Opened %s in My macros."):format(macro.name))
end

function UI:ShowMacroDetail(macro)
	if not self.macroContent then return end
	if not macro or not self.macroDeleteRequest or self.macroDeleteRequest.index ~= macro.index
		or not sameMacro(self.macroDeleteRequest, macro) then
		self:CancelMacroDelete()
	end
	self.displayedMacro = macro

	if not macro then
		local searching = self.activeTab == "macros" and (self:SearchTerm() ~= "" or self:MacroFilter() ~= "all")
		self.macroEmptyHeading:SetText(searching and "No matching macros" or "No macros yet")
		self.macroEmptyText:SetText(searching and "Reset the search and scope to see all saved macros."
			or "Start with a class preset in Library, or write your own in Editor.")
		showIf(self.macroEmptyPresets, not searching)
		showIf(self.macroEmptyNew, not searching)
		showIf(self.macroEmptyClear, searching)
		self.macroContent:Hide()
		self.macroEmpty:Show()
		return
	end

	self.macroContent:Show()
	self.macroEmpty:Hide()
	self.macroIcon:SetTexture(macro.icon or 134400)
	self.macroName:SetText(macro.name)
	self.macroMeta:SetText(("%s macro  -  slot %d  -  %d characters"):format(
		macro.scope == "char" and "Character" or "Account",
		macro.index,
		#macro.body
	))
	self.macroBodyLabel:SetText(("%d / %d"):format(#macro.body, MV.MAX_BODY))
	self.macroBodySet(ColorMacroCommands(macro.body))
end

function UI:CancelMacroDelete()
	self.macroDeleteRequest = nil
	if self.macroDeleteButton then self.macroDeleteButton:SetLabel("Delete") end
end

function UI:DeleteSelected()
	local shown = self.displayedMacro
	local current = MV:GetMacro(self.selectedMacroIndex)
	if not sameMacro(shown, current) then
		self:CancelMacroDelete()
		self:RefreshMacros()
		self:SetStatus("The selection changed. Review it before deleting.", true)
		return
	end
	if not self.macroDeleteRequest then
		self.macroDeleteRequest = current
		self.macroDeleteButton:SetLabel("Confirm delete")
		self:SetStatus(("Delete '%s'? This removes it from WoW. Click Confirm delete to proceed."):format(current.name), true)
		return
	end
	self:CancelMacroDelete()
	local ok, err = MV:DeleteMacro(current.index)
	if not ok then
		self:SetStatus(err, true)
		return
	end
	self.selectedMacroIndex = nil
	self:Refresh()
	self:SetStatus(("Deleted '%s'."):format(current.name), false, "success")
end

function UI:PickupSelected()
	if not self.selectedMacroIndex then
		self:SetStatus("Select a macro first.", true)
		return
	end

	local ok, err = MV:Pickup(self.selectedMacroIndex)
	if not ok then
		self:SetStatus(err or "Could not pick up that macro.", true)
		return
	end

	self:FinishMacroPickup(MV:GetMacro(self.selectedMacroIndex))
end

function UI:DragMacroToBar(macro)
	self.dragConsumedClick = true
	if self:CursorHoldsSomething() then return end
	if not sameMacro(macro, MV:GetMacro(macro.index)) then
		self:RefreshMacros()
		self:SetStatus("That macro changed. Select it again before dragging.", true)
		return
	end
	self:SelectMacro(macro.index)
	GameTooltip:Hide()
	self:PickupSelected()
end

function UI:EditSelected()
	if not self.selectedMacroIndex then
		self:SetStatus("Select a macro first.", true)
		return
	end
	self:LoadEditor(self.selectedMacroIndex)
end

function UI:DuplicateSelected()
	local macro = self.selectedMacroIndex and MV:GetMacro(self.selectedMacroIndex)
	if not macro then
		self:SetStatus("Select a macro first.", true)
		return
	end

	local loaded = self:LoadEditor(nil, {
		name = macro.name,
		body = macro.body,
		icon = macro.icon,
		scope = macro.scope,
	})
	if loaded then self:SetStatus("Editing a copy - change the name, then press Save macro.") end
end

function UI:OpenMacroWindow()
	self.frame:Hide()
	local ok, err = MV:OpenMacroUI()
	if not ok then
		self.frame:Show()
		self:SetStatus(err or "Could not open the macro window.", true)
	end
end

-------------------------------------------------------------------------------
-- Tools tab
-------------------------------------------------------------------------------

local TOOL_TILES = {
	["Frame stack"] = { 1, "layers" }, ["Build info"] = { 2, "info" },
	["Event trace"] = { 3, "record" }, ["API browser"] = { 4, "guides" },
	["Macro window"] = { 5, "window" }, ["Reload UI"] = { 6, "reload" },
	["Script errors on"] = { 7, "bug" }, ["Script errors off"] = { 8, "cross" },
	["Taint log"] = { 9, "flag" }, ["Mouseover frame"] = { 10, "qol-target" },
	["Dump mouseover frame"] = { 11, "search" }, ["Frame stack + hidden"] = { 12, "eye" },
}

function UI:BuildToolsPanel(panel)
	local footer = ActionFooter(panel)
	Section(panel, "Client tools")
	local note = CreateFrame("Frame", nil, panel)
	note:SetPoint("BOTTOMLEFT", 12, 9)
	note:SetPoint("BOTTOMRIGHT", -12, 9)
	note:SetHeight(25)
	Card(note, "control")
	local intro = Text(note, 14, TEXT)
	intro:SetPoint("LEFT", 11, 0)
	intro:SetPoint("RIGHT", -11, 0)
	intro:SetText("Open the client's UI and debug tools. Commands that need the chat box are unavailable in combat.")

	local grid = CreateFrame("Frame", nil, panel)
	grid:SetPoint("TOPLEFT", 0, -45)
	grid:SetPoint("BOTTOMRIGHT", 0, 0)

	local ui = self
	for index, tool in ipairs(MV.TOOLS) do
		local tile = TOOL_TILES[tool.label]
		local position = tile and tile[1] or index
		local column = (position - 1) % 3
		local row = math.floor((position - 1) / 3)

		local entry = CreateFrame("Button", nil, grid)
		local tileWidth = (WIDTH - 64) / 3
		entry:SetSize(tileWidth, 65)
		entry:SetPoint("TOPLEFT", 10 + column * (tileWidth + 10), -row * 74)
		Card(entry, "control")
		local hover = entry:CreateTexture(nil, "HIGHLIGHT")
		hover:SetAllPoints()
		Skin.Paint(hover, C.hover, "SetColorTexture")
		local icon = ActionSkillIcon(entry, tile and glyph(tile[2]) or tool.icon, 24)
		icon:SetPoint("LEFT", 17, 0)
		Skin.TintGlyph(icon, C.accent)

		local divider = entry:CreateTexture(nil, "BORDER")
		divider:SetSize(1, 36)
		divider:SetPoint("LEFT", icon, "RIGHT", 10, 0)
		Skin.Paint(divider, C.divider, "SetColorTexture")
		local label = Text(entry, 17, TEXT)
		label:SetPoint("LEFT", divider, "RIGHT", 13, 9)
		label:SetText(tool.label)

		local detail = Text(entry, 13, MUTED)
		detail:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -2)
		detail:SetWidth(tileWidth - 104)
		detail:SetText(tool.detail or tool.cmd or "open")
		if detail.SetWordWrap then
			detail:SetWordWrap(false)
		end

		local function runTool()
			local ok, err = MV:RunTool(tool)
			if not ok then
				ui:SetStatus(err or "The client blocked that command.", true, "blocked")
			elseif not tool.run then
				ui:SetStatus(("%s: ran %s"):format(tool.label, tool.cmd), false, "success")
				if tool.showNativeWindow then ui.frame:Hide() end
			else
				ui:SetStatus(tool.label .. " complete.", false, "success")
			end
		end
		entry:SetScript("OnClick", runTool)
		AttachTooltip(entry, tool.label, { tool.desc or "", tool.cmd or "" }, column == 2 and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
	end
	local errors = self:MakeButton(footer, "Error log", 122, function() MV:ShowErrors() end)
	errors:SetPoint("LEFT", 490, 0)
	errors:SetHeight(36)
	local diag = self:MakeButton(footer, "Diagnostics", 130, function()
		MV:Diag()
		ui:SetStatus("Diagnostics printed to chat.", false, "success")
	end)
	diag:SetPoint("LEFT", errors, "RIGHT", 8, 0)
	diag:SetHeight(36)
	local settings = {
		{ "Sound", "feedbackSound", "Hear a short preview when you turn on action sounds." },
		{ "Rumble", "feedbackRumble", "Try a short pulse when you turn on gamepad rumble." },
		{ "Reduce motion", "feedbackReduceMotion", "Keep status text and steady highlights without the confirmation flash." },
	}
	local previous = diag
	self.feedbackControls = {}
	for _, setting in ipairs(settings) do
		local label, key, help = unpack(setting)
		local button
		button = self:MakeButton(footer, label, key == "feedbackReduceMotion" and 190 or 145, function()
			MacroVaultProDB = MacroVaultProDB or {}
			local active = not Preference(key)
			SetPreference(key, active)
			button:SetLabel(label .. (active and ": on" or ": off"))
			button:SetActive(active)
			if active and key == "feedbackSound" then
				ui:PreviewFeedback("sound")
			elseif active and key == "feedbackRumble" then
				ui:PreviewFeedback("rumble")
			else
				if key == "feedbackSound" then ui:StopFeedbackSound() end
				if key == "feedbackRumble" then ui:StopFeedbackRumble() end
				ui:SetStatus(label .. (active and " is on." or " is off."))
			end
		end)
		button:SetPoint("LEFT", previous, "RIGHT", 5, 0)
		button:SetHeight(36)
		local active = Preference(key)
		button:SetLabel(label .. (active and ": on" or ": off"))
		button:SetActive(active)
		AttachTooltip(button, label, { help })
        self.feedbackControls[key] = { button = button, label = label }
        previous = button
    end
end

function UI:RefreshProfileControls()
    if self.welcomeCheckbox then self.welcomeCheckbox:SetChecked(Preference("welcomeHidden") == true) end
    for key, control in pairs(self.feedbackControls or {}) do
        local active = Preference(key)
        control.button:SetActive(active)
        control.button:SetLabel(control.label .. (active and ": on" or ": off"))
    end
end

-------------------------------------------------------------------------------
-- Library tab
-------------------------------------------------------------------------------

function UI:BuildLibraryPanel(panel)
	local listPane = CreateFrame("Frame", nil, panel)
	listPane:SetPoint("TOPLEFT")
	listPane:SetPoint("BOTTOMLEFT")
	listPane:SetWidth(346)
	StylePane(listPane, "sidebar")

	local header = Section(listPane, "Template library")
	self.searchHosts.library = listPane
	self.libraryListHeader = header
	self.libraryFilters = {}
	for index, group in ipairs({ "My class", "Class packs", "General", "Targeting", "Utility", "Development" }) do
		local filter = self:MakeButton(listPane, group == "Development" and "Dev tools" or group, 104, function()
			self.libraryGroupFilter = group
			self.libraryPack = nil
			self.libraryList:ResetScroll()
			self:RefreshLibrary()
		end)
		if group == "Development" then filter:SetActionIcon(glyph("bug")) end
		filter:SetHeight(28)
		filter:SetPoint("TOPLEFT", 12 + ((index - 1) % 3) * 109, -83 - math.floor((index - 1) / 3) * 32)
		self.libraryFilters[group] = filter
	end

	local inner = CreateFrame("Frame", nil, listPane)
	inner:SetPoint("TOPLEFT", 12, -152)
	inner:SetPoint("BOTTOMRIGHT", -12, 8)

	self.libraryList = self:CreateList(inner, 43)
	self.libraryList.dragHint = "Click to preview. Drag to the Editor tab icon to stage this template."
	self.libraryList:SetEmptyText("No library macros match.")

	local detail = CreateFrame("Frame", nil, panel)
	detail:SetPoint("TOPLEFT", listPane, "TOPRIGHT", 12, 0)
	detail:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 0)
	StylePane(detail)

	self:BuildLibraryDetail(detail, ActionFooter(panel))
end

function UI:BuildLibraryDetail(detail, footer)
	local ui = self

	local content = CreateFrame("Frame", nil, detail)
	content:SetAllPoints(detail)
	self.libraryContent = content
	Section(content, "Template details")

	local portrait = SkillNode(content, 67, 134400, "Frame")
	portrait:SetPoint("TOPLEFT", 16, -52)
	local icon = portrait.icon
	self.libraryIcon = icon

	local title = Text(content, 27, TEXT)
	title:SetPoint("TOPLEFT", portrait, "TOPRIGHT", 12, -2)
	title:SetWidth(350)
	self.libraryTitle = title

	local group = Text(content, 14, ACCENT)
	group:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 1, -4)
	self.libraryGroup = group

	local use = Text(content, 14, ACCENT)
	use:SetPoint("TOPLEFT", 16, -126)
	use:SetText("When to use it")
	local desc = Text(content, 16, TEXT)
	desc:SetPoint("TOPLEFT", use, "BOTTOMLEFT", 0, -5)
	desc:SetPoint("RIGHT", -16, 0)
	self.libraryDesc = desc
	local controls = Text(content, 14, MUTED)
	controls:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -5)
	controls:SetPoint("RIGHT", -16, 0)
	self.libraryControls = controls

	local requirements = Text(content, 14, MUTED)
	requirements:SetPoint("TOPLEFT", 16, -218)
	requirements:SetPoint("RIGHT", -16, 0)
	requirements:SetWordWrap(false)
	self.libraryRequirements = requirements

	local bodyLabel = Text(content, 20, TEXT)
	bodyLabel:SetPoint("TOPLEFT", 16, -242)
	bodyLabel:SetText("Macro preview")
	local bodyCount = Text(content, 14, MUTED, "RIGHT")
	bodyCount:SetPoint("TOPRIGHT", -16, -246)
	self.libraryBodyLabel = bodyCount

	local bodyBox = CreateFrame("Frame", nil, content)
	bodyBox:SetPoint("TOPLEFT", 16, -266)
	bodyBox:SetPoint("BOTTOMRIGHT", -16, 90)
	Card(bodyBox, "scrim")
	SetBorderColor(bodyBox, unpack(C.border))

	self.libraryBodySet = select(3, CreateBodyView(bodyBox))

	local scopeLabel = Text(content, 11, MUTED)
	scopeLabel:SetPoint("BOTTOMLEFT", 16, 55)
	scopeLabel:SetText("Scope")
	local account = ui:MakeButton(content, "Account", 92, function() ui:SetLibraryScope("account") end)
	account:SetPoint("LEFT", scopeLabel, "RIGHT", 10, 0)
	local character = ui:MakeButton(content, "This character", 142, function() ui:SetLibraryScope("char") end)
	character:SetPoint("LEFT", account, "RIGHT", 6, 0)
	self.libraryScopeButtons = { account = account, char = character }
	local reuse = ui:MakeButton(content, "Use character copy", 182, function() ui:ToggleLibraryScope() end)
	reuse:SetPoint("RIGHT", content, "RIGHT", -16, 0)
	reuse:SetPoint("TOP", account, "TOP", 0, 0)
	self.libraryOtherScope = reuse

	local savedState = Text(content, 14, MUTED)
	savedState:SetPoint("BOTTOMLEFT", 16, 30)
	savedState:SetPoint("BOTTOMRIGHT", -16, 30)
	self.librarySavedState = savedState

	local createPickup = ui:MakeButton(footer, "Create & pick up", 186, function()
		if ui.libraryNameConflict then ui:EditLibraryMacro() else ui:CreateLibraryMacro(true) end
	end)
	createPickup:SetPoint("RIGHT", -7, 0)
	createPickup:SetHeight(36)
	Primary(createPickup)
	local create = ui:MakeButton(footer, "Create macro", 172, function()
		local item = ui.selectedLibrary
		if not item then return end
		local saved = ui:FindSavedLibraryPreset(item)
		if saved then ui:ShowSavedMacro(saved) else ui:CreateLibraryMacro(false) end
	end)
	create:SetHeight(36)
	create:SetPoint("RIGHT", createPickup, "LEFT", -8, 0)

	local edit = ui:MakeButton(footer, "Customize", 142, function() ui:EditLibraryMacro() end)
	edit:SetHeight(36)
	edit:SetPoint("RIGHT", create, "LEFT", -8, 0)
	edit.fixedActionIcon = actionIconFor("Edit template")
	edit:SetActionIcon(edit.fixedActionIcon)
	self.libraryActions = footer
	AttachTooltip(edit, "Open in Editor", { "Opens a draft. Use Save macro in Editor when it is ready." })
	local add = ui:MakeButton(footer, "Create & add to Maker", 205, function() ui:CreateLibraryMacro(false, true) end)
	add:SetHeight(36)
	add:SetPoint("RIGHT", edit, "LEFT", -8, 0)
	add.fixedActionIcon = actionIconFor("Add to Maker")
	add:SetActionIcon(add.fixedActionIcon)
	AttachTooltip(add, "Add preset to Maker", { "Uses the chosen scope. A matching saved macro goes straight into the tree." }, "ANCHOR_LEFT")
	self.libraryPrimary, self.librarySaveAction, self.libraryCustomize, self.libraryMakerAction = createPickup, create, edit, add

	local empty = Text(detail, 12, MUTED, "CENTER")
	empty:SetPoint("CENTER", 0, 30)
	empty:SetWidth(320)
	empty:SetText("Select a library macro on the left.")
	self.libraryEmpty = empty
end

function UI:LibraryPresetStatus(item)
	if not item.class then return nil end
	if not self.libraryPlayerPack or item.classToken ~= self.libraryPlayerPack.id then
		return item.class .. " preset", MUTED
	end
	if self.libraryEnglishSpells == false then return "English spell names. Use Edit to localize.", ACCENT end
	if not self.librarySpellIcons then return "Check requirements in your spellbook", MUTED end

	local missing = {}
	if not self.librarySpellIcons[item.spell] then missing[#missing + 1] = item.spell end
	if item.extraSpell and not self.librarySpellIcons[item.extraSpell] then missing[#missing + 1] = item.extraSpell end
	if #missing > 0 then return "Learn " .. table.concat(missing, " and "), ACCENT end
	return "Spells learned", MINT
end

function UI:LibraryIconFor(item)
	return (item.class and self.libraryPlayerPack and item.classToken == self.libraryPlayerPack.id
		and self.librarySpellIcons and self.librarySpellIcons[item.spell]) or item.icon
end

function UI:RenderLibraryRow(row, item)
	row.icon:SetTexture(self:LibraryIconFor(item))
	row.name:SetText(item.label)
	local status, color = self:LibraryPresetStatus(item)
	row.tag:SetText(item.presets and ("%d presets"):format(#item.presets)
		or (status and (item.group .. "  •  " .. status)) or item.group)
	color = color or MUTED
	row.tag:SetTextColor(color[1], color[2], color[3])
end

function UI:RefreshLibrary()
	if not self.libraryList then return end

	local term = self:SearchTerm()
	local items = {}
	self.libraryPlayerPack = MV:PlayerClassMacroPack()
	local group = self.libraryGroupFilter or (self.libraryPlayerPack and "My class" or "General")
	for label, button in pairs(self.libraryFilters or {}) do button:SetActive(label == group) end

	local pack = group == "My class" and self.libraryPlayerPack or group == "Class packs" and self.libraryPack or nil
	local classIndex = group == "Class packs" and not pack
	local source = pack and pack.presets or classIndex and MV.CLASS_MACRO_PACKS
		or group ~= "My class" and MV.LIBRARY or {}
	local locale = type(GetLocale) == "function" and GetLocale()
	self.libraryEnglishSpells = not locale or locale == "enUS" or locale == "enGB"
	self.librarySpellIcons = nil
	if pack and pack == self.libraryPlayerPack and self.libraryEnglishSpells then
		local ok, spells = pcall(makerSpellbook)
		if ok and #spells > 0 then
			self.librarySpellIcons = {}
			for _, spell in ipairs(spells) do self.librarySpellIcons[spell.name] = spell.icon end
		end
	end
	for _, item in ipairs(source) do
		if (pack or classIndex or group == "General" or group == item.group)
			and matches(table.concat({item.label, item.class or "", item.group or "", item.desc or "", item.body or ""}, " "), term) then
			items[#items + 1] = item
		end
	end

	if self.librarySpellIcons then
		-- Keep the playstyle order within each group and bring usable spells forward.
		local ready, locked = {}, {}
		for _, item in ipairs(items) do
			local bucket = self.librarySpellIcons[item.spell]
				and (not item.extraSpell or self.librarySpellIcons[item.extraSpell]) and ready or locked
			bucket[#bucket + 1] = item
		end
		for _, item in ipairs(locked) do ready[#ready + 1] = item end
		items = ready
	end

	local heading = pack and (pack.label .. " presets") or classIndex and "Class packs" or "Template library"
	self.libraryListHeader:SetText(("%s  %d"):format(heading, #items))
	if self.activeTab == "library" and self.searchPlaceholder then
		self.searchPlaceholder:SetText(classIndex and "Find a class" or pack and "Search spells or roles" or SEARCH_LABELS.library)
	end
	self.libraryList:SetEmptyText(group == "My class" and not pack
		and "No presets for this class. Browse Class packs." or "No matches.")
	self.libraryEmpty:SetText(classIndex and "Choose a class on the left."
		or "Select a library macro on the left.")
	self.libraryList.dragHint = classIndex and "Click to browse this class pack."
		or "Click to preview. Drag to the Editor tab icon to stage this template."
	local function payload(item)
		local icon = self:LibraryIconFor(item)
		return { syntax = { name = item.label, text = item.body, role = "line", icon = icon }, icon = icon }
	end
	self.libraryList:SetItems(
		items,
		function(row, item) self:RenderLibraryRow(row, item) end,
		function(item)
			if item.presets then
				GameTooltip:Hide()
				self.libraryPack = item
				self.search:SetText("")
				self.libraryList:ResetScroll()
				self:RefreshLibrary()
			else
				self:SelectLibrary(item)
			end
		end,
		function(item) if item.body then self:PressDrag(payload(item)) end end,
		function(item) if item.body then self:BeginDrag(payload(item), "client") end end
	)

	if classIndex then
		self:SelectLibrary(nil)
		return
	end
	for _, item in ipairs(items) do
		if self.selectedLibrary and item.id == self.selectedLibrary.id then
			self:SelectLibrary(item)
			return
		end
	end
	self:SelectLibrary(items[1])
end

function UI:SelectLibrary(item)
	self.selectedLibrary = item
	if self.libraryList then
		self.libraryList:SetSelected(item and item.id)
	end
	self:ShowLibraryDetail(item)
end

function UI:FindSavedLibraryPreset(item, scope)
	scope = scope or self.libraryScope
	local presetBody = MV:ComparableMacroBody(item.body)
	local saved, count = nil, 0
	for _, macro in ipairs(MV:GetMacros()) do
		if macro.name == item.label and macro.scope == scope then
			count = count + 1
			if not saved and MV:ComparableMacroBody(macro.body) == presetBody then saved = macro end
		end
	end
	return saved, count > (saved and 1 or 0)
end

function UI:UpdateLibraryActions(item)
	local saved, conflict = self:FindSavedLibraryPreset(item)
	self.libraryNameConflict = not saved and conflict
	local badge = self.librarySavedState
	local color = conflict and C.manual or (saved and MINT or MUTED)
	local scope = self.libraryScope == "char" and "this character" or "your account"
	local otherScope = self.libraryScope == "char" and "account" or "char"
	local elsewhere = not saved and self:FindSavedLibraryPreset(item, otherScope)
	local status
	if saved then
		status = ("Saved on %s in slot %d%s"):format(scope, saved.index, conflict and ". More than one macro uses this name." or ".")
	elseif conflict then
		status = "A different macro uses this name. Customize the preset and change its name."
	elseif elsewhere then
		status = ("Saved on %s in slot %d. The selected scope will create a new copy."):format(
			otherScope == "char" and "this character" or "your account", elsewhere.index)
		color = ACCENT
	else
		status = ("Creates a new macro on %s."):format(scope)
	end
	badge:SetText(status)
	badge:SetTextColor(color[1], color[2], color[3])
	self.libraryOtherScope:SetLabel(otherScope == "char" and "Use character copy" or "Use account copy")
	showIf(self.libraryOtherScope, elsewhere)
	self.libraryPrimary:SetLabel(self.libraryNameConflict and "Customize to rename" or (saved and "Pick up" or "Create & pick up"))
	self.librarySaveAction:SetLabel(saved and "View saved macro" or "Create macro")
	self.libraryMakerAction:SetLabel(saved and "Add to Maker" or "Create & add to Maker")
	showIf(self.librarySaveAction, not self.libraryNameConflict)
	showIf(self.libraryCustomize, not self.libraryNameConflict)
	showIf(self.libraryMakerAction, not conflict)
end

function UI:ShowLibraryDetail(item)
	if not self.libraryContent then return end
	showIf(self.libraryActions, item ~= nil)

	if not item then
		self.libraryContent:Hide()
		self.libraryEmpty:Show()
		return
	end

	self.libraryContent:Show()
	self.libraryEmpty:Hide()
	self.libraryIcon:SetTexture(self:LibraryIconFor(item))
	self.libraryTitle:SetText(item.label)
	self.libraryGroup:SetText(item.group)
	self.libraryDesc:SetText(item.desc or "")
	self.libraryControls:SetText(item.controls or "")
	local status, color = self:LibraryPresetStatus(item)
	self.libraryRequirements:SetText(status or "")
	color = color or MUTED
	self.libraryRequirements:SetTextColor(color[1], color[2], color[3])
	self.libraryBodyLabel:SetText(("%d / %d"):format(#item.body, MV.MAX_BODY))
	self.libraryBodySet(ColorMacroCommands(item.body))
	for scope, button in pairs(self.libraryScopeButtons) do button:SetActive(self.libraryScope == scope) end
	self:UpdateLibraryActions(item)
end

function UI:ToggleLibraryScope()
	self:SetLibraryScope(self.libraryScope == "char" and "account" or "char")
end

function UI:SetLibraryScope(scope)
	self.libraryScope = scope
	if MacroVaultProDB then
		SetPreference("perCharacter", self.libraryScope == "char")
	end
	if self.selectedLibrary then
		self:ShowLibraryDetail(self.selectedLibrary)
	end
	self:SetStatus(self.libraryScope == "char"
		and "New library macros go to this character."
		or "New library macros are account-wide.")
end

function UI:CreateLibraryMacro(pickup, addToMaker)
	local item = self.selectedLibrary
	if not item then
		self:SetStatus("Select a library macro first.", true)
		return
	end
	local maker
	if addToMaker then
		if not self.makerStepChild then self:SetStatus("Maker is unavailable.", true, "blocked"); return end
		maker = MV:GetMaker()
		if #maker.steps >= MV.MAKER_MAX_STEPS then
			self:SetStatus("The Maker tree is full. Remove a step before adding a preset.", true, "blocked")
			return
		end
		if maker.mode == "sequence" then
			self:SetStatus("Switch Maker to priority mode to add a saved macro.", true, "blocked")
			return
		end
	end

	local retry = self.libraryPickupRetry
	local index, err
	local existing, conflict = self:FindSavedLibraryPreset(item)
	if conflict and (not existing or addToMaker) then
		self:SetStatus("A macro already uses that name in this scope. Customize the preset with a different name.", true, "blocked")
		return
	end
	if pickup and retry and retry.template == item.id and retry.macro.scope == self.libraryScope
		and sameMacro(retry.macro, MV:GetMacro(retry.macro.index)) then
		index = retry.macro.index
	elseif existing then
		index = existing.index
	end
	if not index then
		index, err = MV:CreateMacro(item.label, item.body, self:LibraryIconFor(item), self.libraryScope == "char")
	end
	if not index then
		self:SetStatus(err or "Could not create the macro.", true, "blocked")
		return
	end

	local macro = MV:GetMacro(index)
	self.selectedMacroIndex = index
	self:UpdateLibraryActions(item)

	if addToMaker then
		if MV:MatchesMakerOutput(maker, macro) then
			self:SetStatus("This preset is the macro Maker builds. Choose a different output name before adding it.", true, "blocked")
			return
		end
		self:MakerRun("add preset", self.MakerAddMacro, macro, true)
	elseif pickup then
		local ok, pickupError = MV:Pickup(index)
		if ok then
			self.libraryPickupRetry = nil
			self:FinishMacroPickup(macro)
		else
			self.libraryPickupRetry = macro and { template = item.id, macro = macro }
			self:SetStatus(pickupError or "Created the macro, but could not pick it up.", true)
		end
	elseif existing then
		self:SetStatus(("'%s' is already saved in slot %d."):format(item.label, index))
	else
		self:SetStatus(("Created '%s' in slot %d."):format(macro and macro.name or item.label, index), false, "success")
	end
end

function UI:EditLibraryMacro()
	local item = self.selectedLibrary
	if not item then
		self:SetStatus("Select a library macro first.", true)
		return
	end
	self:LoadEditor(nil, {
		name = item.label,
		body = item.body,
		icon = self:LibraryIconFor(item),
		scope = self.libraryScope,
	})
end

function UI:BuildMacroSkills(panel)
	local tree = CreateFrame("Frame", nil, panel)
	tree:SetPoint("TOPLEFT")
	tree:SetPoint("BOTTOMLEFT")
	tree:SetWidth(740)
	StylePane(tree)
	Section(tree, "Macro syntax")

	local detail = CreateFrame("Frame", nil, panel)
	detail:SetPoint("TOPLEFT", tree, "TOPRIGHT", 10, 0)
	detail:SetPoint("BOTTOMRIGHT")
	Skin.Panel(detail, nil, nil, "inset", INSPECTOR_FILL):SetColorTexture(unpack(INSPECTOR_FILL))

	local title = Section(detail, "")
	local lessonPortrait = SkillNode(title:GetParent(), 32, 134400, "Frame")
	lessonPortrait:SetPoint("LEFT", 10, 0)
	title:ClearAllPoints()
	title:SetPoint("LEFT", lessonPortrait, "RIGHT", 10, 0)
	title:SetPoint("RIGHT", -12, 0)
	local description = Text(detail, 15, TEXT)
	description:SetPoint("TOPLEFT", 14, -53)
	description:SetPoint("TOPRIGHT", -14, -53)
	description:SetJustifyV("TOP")
	local useCase = Text(detail, 14, TEXT)
	useCase:SetPoint("TOPLEFT", description, "BOTTOMLEFT", 0, -12)
	useCase:SetPoint("TOPRIGHT", description, "BOTTOMRIGHT", 0, -12)
	useCase:SetJustifyV("TOP")
	local exampleLabel = Text(detail, 14, MUTED)
	exampleLabel:SetPoint("TOPLEFT", useCase, "BOTTOMLEFT", 0, -13)
	exampleLabel:SetPoint("TOPRIGHT", useCase, "BOTTOMRIGHT", 0, -13)

	local example = CreateFrame("Frame", nil, detail)
	example:SetPoint("TOPLEFT", exampleLabel, "BOTTOMLEFT", 0, -4)
	example:SetPoint("TOPRIGHT", exampleLabel, "BOTTOMRIGHT", 0, -4)
	example:SetHeight(98)
	Card(example, "scrim")
	local _, _, setExample = CreateBodyView(example)

	local open = self:MakeButton(detail, "Try in Editor", 156, function()
		local skill = self.selectedMacroSkill
		if skill and self:LoadEditor(nil, {
			name = skill.label, icon = skill.icon, body = skill.body,
		}) then
			self:SetStatus("Class example loaded. Check your spell and item names before saving.", false, "success")
		end
	end)
	open:SetPoint("TOPLEFT", example, "BOTTOMLEFT", 0, -10)
	open:SetPoint("TOPRIGHT", example, "BOTTOMRIGHT", 0, -10)
	open:SetHeight(40)
	Primary(open)

	local aliasLabel = Text(detail, 11, MUTED)
	aliasLabel:SetPoint("TOPLEFT", open, "BOTTOMLEFT", 0, -8)
	local aliasSearch = self:MakeEditBox(detail, 205, 24)
	aliasSearch:SetPoint("RIGHT", detail, "RIGHT", -14, 0)
	aliasSearch:SetPoint("TOP", open, "BOTTOM", 0, -6)
	aliasSearch:SetScript("OnEnterPressed", function(box) box:ClearFocus() end)
	aliasSearch:SetScript("OnEscapePressed", function(box)
		box:SetText("")
		box:ClearFocus()
	end)
	local aliasPlaceholder = Text(aliasSearch, 14, MUTED)
	aliasPlaceholder:SetPoint("LEFT", 8, 0)
	aliasPlaceholder:SetText("Search slash commands")
	local aliasesPane = CreateFrame("Frame", nil, detail)
	aliasesPane:SetPoint("TOPLEFT", aliasLabel, "TOPLEFT", 0, -28)
	aliasesPane:SetPoint("BOTTOMRIGHT", -14, 60)
	StylePane(aliasesPane, "sidebar")
	local aliasesList = self:BuildPagedSyntaxList(aliasesPane, "Click or drag onto the Editor tab icon.",
		"This client exposes no slash aliases.", function(item) self:SendToSyntaxBuilder(item) end)
	local aliases, aliasIcon
	local function filterAliases()
		local term = MV.trim(aliasSearch:GetText()):lower()
		showIf(aliasPlaceholder, term == "")
		local entries = {}
		for _, alias in ipairs(aliases or {}) do
			if matches(alias, term) then
				entries[#entries + 1] = { key = alias, name = alias, text = alias, role = "command", icon = aliasIcon }
			end
		end
		aliasLabel:SetText(("%d slash commands"):format(#entries))
		aliasesList:SetEmptyText(term ~= "" and "No slash commands match." or "This client exposes no slash aliases.")
		aliasesList:SetEntries(entries)
	end
	aliasSearch:SetScript("OnTextChanged", filterAliases)

	local root = CreateFrame("Frame", nil, tree)
	root:SetSize(206, 36)
	root:SetPoint("TOP", 0, -48)
	Card(root, "footer")
	SetBorderColor(root, unpack(C.divider))
	local rootLabel = Text(root, 20, TEXT, "CENTER")
	rootLabel:SetPoint("CENTER")
	rootLabel:SetText("Macro Skills")
	local rootStem = tree:CreateTexture(nil, "BORDER")
	rootStem:SetPoint("TOP", root, "BOTTOM")
	rootStem:SetSize(2, 8)
	Skin.Paint(rootStem, C.accentLine, "SetColorTexture")
	local branches = MV.MACRO_SKILL_BRANCHES or {}
	local branchWidth, branchSpacing = 220, 244
	local nodes = {}
	local lessons = {}
	self.macroSkillNodes = nodes
	if #branches > 1 then
		local connector = tree:CreateTexture(nil, "BORDER")
		connector:SetPoint("TOPLEFT", 16 + branchWidth / 2, -89)
		connector:SetSize((#branches - 1) * branchSpacing, 2)
		Skin.Paint(connector, ACCENT, "SetColorTexture", 0.82)
	end
	local current = 1
	local previous, nextLesson
	local function selectSkill(position)
		local node, skill = nodes[position], lessons[position]
		if not node then return end
		if current ~= position then self:Feedback("select") end
		current = position
		if self.selectedMacroSkillNode then
			self.selectedMacroSkillNode:SetActive(false)
			local fill = self.selectedMacroSkillNode.normalFill
			if fill then Skin.Paint(fill, C.control, "SetColorTexture") end
		end
		local selected = MV:MacroSkillExample(skill)
		self.selectedMacroSkill, self.selectedMacroSkillNode = selected, node
		node:SetActive(true)
		if node.normalFill then node.normalFill:SetColorTexture(unpack(C.selected)) end
		showIf(previous, position > 1)
		showIf(nextLesson, position < #nodes)
		title:SetText(skill.label)
		lessonPortrait.icon:SetTexture(skill.icon)
		description:SetText(skill.desc)
		useCase:SetText(selected.use)
		exampleLabel:SetText(selected.class:upper() .. " EXAMPLE")
		setExample(ColorMacroCommands(selected.body))
		showIf(aliasLabel, skill.commandIndex)
		showIf(aliasSearch, skill.commandIndex)
		showIf(aliasesPane, skill.commandIndex)
		if skill.commandIndex then
			aliases, aliasIcon = MV:ClientSlashAliases(), skill.icon
			filterAliases()
		else
			aliasSearch:ClearFocus()
		end
	end
	previous = self:MakeButton(detail, "Previous", 124, function() selectSkill(current - 1) end)
	previous:SetPoint("BOTTOMLEFT", 14, 18)
	previous:SetHeight(35)
	nextLesson = self:MakeButton(detail, "Next", 124, function() selectSkill(current + 1) end)
	nextLesson:SetPoint("BOTTOMRIGHT", -14, 18)
	nextLesson:SetHeight(35)
	previous:Hide()
	nextLesson:Hide()

	for column, branch in ipairs(branches) do
		local x = 16 + (column - 1) * branchSpacing
		local heading = CreateFrame("Frame", nil, tree)
		heading:SetSize(branchWidth, 28)
		heading:SetPoint("TOPLEFT", x, -100)
		Card(heading, "footer")
		SetBorderColor(heading, unpack(C.divider))
		local header = Text(heading, 17, ACTIVE_BAR, "CENTER")
		header:SetPoint("CENTER")
		header:SetText(branch.label)
		local branchIcon = heading:CreateTexture(nil, "ARTWORK")
		branchIcon:SetSize(17, 17)
		branchIcon:SetPoint("LEFT", 10, 0)
		branchIcon:SetTexture(branch.icon)
		local link = tree:CreateTexture(nil, "BORDER")
		link:SetPoint("BOTTOM", heading, "TOP")
		link:SetSize(2, 9)
		Skin.Paint(link, ACCENT, "SetColorTexture", 0.82)
		local stem = tree:CreateTexture(nil, "BORDER")
		stem:SetPoint("TOPLEFT", tree, "TOPLEFT", x + 5, -124)
		stem:SetWidth(2)
		stem:SetHeight(#branch.lessons * 43 - 15)
		Skin.Paint(stem, C.accentLine, "SetColorTexture")
		for row, skill in ipairs(branch.lessons) do
			local position = #nodes + 1
			local node = self:MakeButton(tree, skill.label, 200, function()
				if self.drag or self.dragConsumedClick then return end
				GameTooltip:Hide()
				selectSkill(position)
			end)
			if node.SetActionIcon then node:SetActionIcon(skill.icon) end
			node:SetHeight(33)
			node:SetPoint("TOPLEFT", x + 20, -137 - (row - 1) * 43)
			self:BindContentDrag(node, function()
				local sample = MV:MacroSkillExample(skill)
				return { syntax = { name = skill.label, text = sample.body, role = "line", icon = skill.icon }, icon = skill.icon }
			end)
			AttachTooltip(node, skill.label, { "Click to view. Drag to the Editor tab icon to add the class example." })
			local twig = tree:CreateTexture(nil, "BORDER")
			twig:SetPoint("RIGHT", node, "LEFT")
			twig:SetSize(15, 2)
			Skin.Paint(twig, ACCENT, "SetColorTexture", 0.82)
			nodes[position], lessons[position] = node, skill
		end
	end
	selectSkill(1)
end

-------------------------------------------------------------------------------
-- Editor tab
-------------------------------------------------------------------------------

function UI:BuildEditorPanel(panel)
	local footer = ActionFooter(panel)
	local ui = self

	StylePane(panel)
	local header = Section(panel, "New macro")
	self.editorHeader = header

	local nameLabel = Text(panel, 15, TEXT)
	nameLabel:SetPoint("TOPLEFT", 104, -53)
	nameLabel:SetText("Name")

	local name = ui:MakeEditBox(panel, 248, 33)
	name:SetPoint("TOPLEFT", 104, -75)
	name:SetMaxLetters(MV.MAX_NAME)
	self.editorName = name

	local iconLabel = Text(panel, 15, TEXT)
	iconLabel:SetPoint("TOPLEFT", 369, -53)
	iconLabel:SetText("Icon (file ID or texture path)")

	local icon = ui:MakeEditBox(panel, 240, 33)
	icon:SetPoint("TOPLEFT", 369, -75)
	self.editorIcon = icon

	local portrait = SkillNode(panel, 71, 134400, "Frame")
	portrait:SetPoint("TOPLEFT", 17, -48)
	local preview = portrait.icon
	self.editorIconPreview = preview

	icon:SetScript("OnTextChanged", function()
		local value = MV.trim(icon:GetText())
		if value == "" then value = 134400 end
		preview:SetTexture(tonumber(value) or value)
	end)

	local scopeLabel = Text(panel, 15, TEXT)
	scopeLabel:SetPoint("TOPLEFT", 624, -53)
	scopeLabel:SetText("Scope")

	self.scopeButtons = {}
	local account = ui:MakeButton(panel, "Account-wide", 126, function() ui:SetEditorScope("account") end)
	account:SetPoint("TOPLEFT", 624, -75)
	account:SetHeight(34)

	local character = ui:MakeButton(panel, "Character only", 136, function() ui:SetEditorScope("char") end)
	character:SetPoint("LEFT", account, "RIGHT", 6, 0)
	character:SetHeight(34)

	self.scopeButtons.account = account
	self.scopeButtons.char = character

	local scopeNote = Text(panel, 10, MUTED)
	scopeNote:SetPoint("TOPLEFT", account, "BOTTOMLEFT", 0, -5)
	scopeNote:SetText("choose where new macros live")
	self.scopeNote = scopeNote

	local bodyLabel = Text(panel, 12, TEXT)
	bodyLabel:SetPoint("TOPLEFT", 14, -139)
	bodyLabel:SetText("Macro text")
	local textActions = ui:MakeButton(panel, "Text actions", 112, function() ui:OpenEditorTextActions() end)
	textActions:SetPoint("LEFT", bodyLabel, "RIGHT", 10, 0)
	textActions:SetActionIcon(glyph("sliders"))
	textActions:SetHeight(22)

	local body = CreateFrame("EditBox", nil, panel)
	body:SetPoint("TOPLEFT", 14, -155)
	body:SetPoint("BOTTOMRIGHT", -14, 16)
	body:SetMultiLine(true)
	body:SetAutoFocus(false)
	Skin.Font(body, 14)
	Skin.Paint(body, TEXT, "SetTextColor")
	body:SetTextInsets(12, 12, 11, 31)
	body:SetMaxLetters(4000)
	Card(body, "scrim")
	SetBorderColor(body, unpack(C.border))
	local counter = Text(body, 13, MUTED, "RIGHT")
	counter:SetPoint("BOTTOMRIGHT", -12, 8)
	counter:SetText(("0 / %d · %d free"):format(MV.MAX_BODY, MV.MAX_BODY))
	self.editorCounter = counter
	body:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	body:SetScript("OnEditFocusGained", function(self)
        Skin.Focus(self, true)
        if not Polestar then SetBorderColor(self, ACCENT[1], ACCENT[2], ACCENT[3], 1) end
    end)
    body:SetScript("OnEditFocusLost", function(self)
        Skin.Focus(self, false)
        if not Polestar then SetBorderColor(self, unpack(C.border)) end
	end)
	body:SetScript("OnTextChanged", function(self)
		local count = #(self:GetText() or "")
		counter:SetText(("%d / %d · %s"):format(count, MV.MAX_BODY, count > MV.MAX_BODY
			and ("%d over"):format(count - MV.MAX_BODY) or ("%d free"):format(MV.MAX_BODY - count)))
		if count > MV.MAX_BODY then
			counter:SetTextColor(1, 0.5, 0.45)
		else
			counter:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
		end
	end)
	self.editorBody = body
	body:SetScript("OnReceiveDrag", function() ui:TakeSyntaxCursor(false) end)
	body:SetScript("OnMouseUp", function(_, key)
		if key == "LeftButton" then ui:TakeSyntaxCursor(false) end
	end)
	local draft = CreateFrame("Frame", nil, header:GetParent())
	draft:SetSize(146, 27)
	draft:SetPoint("RIGHT", -12, 0)
	Card(draft, "control")
	local draftLabel = Text(draft, 14, TEXT, "CENTER")
	draftLabel:SetPoint("CENTER")
	draftLabel:SetText("Unsaved changes")
	draft:Hide()
	self.editorDraftIndicator = draft
	for _, field in ipairs({ name, icon, body }) do
		field:HookScript("OnTextChanged", function() ui:UpdateEditorDraftIndicator() end)
	end

	local save = ui:MakeButton(footer, "Save macro", 186, function()
		if ui.editorAction == "pickup" then ui:PickupEditor() else ui:SaveEditor() end
	end)
	save:SetHeight(36)
	save:SetPoint("RIGHT", -7, 0)
	Primary(save)

	self.editorPrimary = save
	local readiness = Text(footer, 14, MUTED)
	readiness:SetPoint("LEFT", 383, 0)
	readiness:SetWidth(420)
	self.editorReadiness = readiness

	local fresh = ui:MakeButton(footer, "Clear draft", 116, function()
		if ui:LoadEditor(nil, nil) then ui:SetStatus("Draft cleared. Ready for a new macro.") end
	end)
	fresh:SetPoint("LEFT", 8, 0)
	fresh:SetHeight(36)
	AttachTooltip(fresh, "Clear the Editor draft", { "Start a blank draft. Saved macros are kept." })

	local macroUI = ui:MakeButton(footer, "Macro UI", 102, function() ui:OpenMacroWindow() end)
	macroUI:SetPoint("LEFT", fresh, "RIGHT", 8, 0)
	local syntax = ui:MakeButton(footer, "Syntax", 106, function() ui:ShowSyntaxPalette(not ui.syntaxPanel:IsShown()) end)
	syntax:SetPoint("LEFT", macroUI, "RIGHT", 8, 0)
	syntax:SetHeight(36)
	self.editorSyntaxButton = syntax
	local skills = ui:MakeButton(footer, "Skills", 100, function() ui:SwitchTab("skills") end)
	skills:SetHeight(36)
	skills:SetPoint("RIGHT", save, "LEFT", -8, 0)
	local revert = ui:MakeButton(footer, "Reload saved", 112, function()
		if ui.editorIndex and ui:LoadEditor(ui.editorIndex) then ui:SetStatus("Saved macro loaded.") end
	end)
	revert:SetPoint("RIGHT", skills, "LEFT", -8, 0)
	revert:Hide()
	self.editorRevert = revert

	self:BuildEditorSyntax(panel, bodyLabel)
	self:UpdateEditorScope()
end

function UI:BindContentDrag(button, payload)
	button:RegisterForDrag("LeftButton")
	button:SetScript("OnMouseDown", function(_, mouse)
		if mouse ~= "LeftButton" then return end
		self.dragConsumedClick = nil
		self:PressDrag(payload())
	end)
	button:SetScript("OnDragStart", function() self:BeginDrag(payload(), "client") end)
	button:SetScript("OnDragStop", function() self:DropDrag() end)
end

function UI:SetSyntaxList(list, entries, selectEntry)
	local function payload(item) return { syntax = item, icon = item.icon } end
	list:SetItems(entries, function(row, item)
		row.icon:SetTexture(item.icon or 134400)
		row.name:SetText(item.name)
		row.tag:SetText(item.text:match("^[^\n]*") or "")
	end, selectEntry, function(item) self:PressDrag(payload(item)) end,
		function(item) self:BeginDrag(payload(item), "client") end)
end

local SYNTAX_PAGE_SIZE = 16

function UI:BuildPagedSyntaxList(parent, hint, empty, selectEntry)
	local scrollArea = CreateFrame("Frame", nil, parent)
	scrollArea:SetPoint("TOPLEFT")
	scrollArea:SetPoint("BOTTOMRIGHT", 0, 29)
	local list = self:CreateList(scrollArea, 44)
	list.showPayload = true
	list.dragHint = hint
	list:SetEmptyText(empty)
	local label = Text(parent, 13, MUTED, "CENTER")
	label:SetPoint("BOTTOM", 0, 5)
	local previous, nextPage
	local entries, page = {}, 1
	local function showPage(wanted)
		local pages = math.max(1, math.ceil(#entries / SYNTAX_PAGE_SIZE))
		page = math.max(1, math.min(pages, wanted))
		local items = {}
		for i = (page - 1) * SYNTAX_PAGE_SIZE + 1, math.min(page * SYNTAX_PAGE_SIZE, #entries) do
			items[#items + 1] = entries[i]
		end
		list:ResetScroll()
		self:SetSyntaxList(list, items, selectEntry)
		label:SetText(pages > 1 and ("%d / %d pages"):format(page, pages) or "")
		showIf(previous, page > 1)
		showIf(nextPage, page < pages)
	end
	previous = self:MakeButton(parent, "Previous", 78, function() showPage(page - 1) end)
	previous:SetPoint("BOTTOMLEFT")
	nextPage = self:MakeButton(parent, "Next", 78, function() showPage(page + 1) end)
	nextPage:SetPoint("BOTTOMRIGHT")
	previous:Hide()
	nextPage:Hide()
	function list:SetEntries(newEntries)
		entries = newEntries
		showPage(1)
	end
	return list
end

local SYNTAX_MAX_PARTS = 10
local SYNTAX_FILTERS = { "All", "Commands", "Tokens", "Lua", "Objects", "Examples" }

function UI:BuildEditorSyntax(panel, bodyLabel)
	self.syntaxChips, self.syntaxButtons = {}, {}
	self.syntaxFilter = "All"
	self.editorBodyLabel = bodyLabel
	local palette = CreateFrame("Frame", nil, panel)
	palette:SetPoint("TOPRIGHT", -14, -44)
	palette:SetPoint("BOTTOMRIGHT", -14, 16)
	palette:SetWidth(326)
	Skin.Panel(palette, nil, nil, "inset", INSPECTOR_FILL):SetColorTexture(unpack(INSPECTOR_FILL))
	Section(palette, "Syntax palette")
	self.syntaxPanel = palette

	local search = self:MakeEditBox(palette, 302, 27)
	search:SetPoint("TOPLEFT", 12, -46)
	local placeholder = Text(search, 14, MUTED)
	placeholder:SetPoint("LEFT", 9, 0)
	placeholder:SetText("Search commands, tokens, or objects")
	search:SetScript("OnTextChanged", function(box)
		showIf(placeholder, box:GetText() == "")
		self:FilterSyntaxCatalog()
	end)
	search:SetScript("OnEnterPressed", function(box) box:ClearFocus() end)
	self.syntaxSearch = search

	self.syntaxFilters = {}
	for i, group in ipairs(SYNTAX_FILTERS) do
		local button = self:MakeButton(palette, group, 98, function()
			self.syntaxFilter = group
			self:FilterSyntaxCatalog()
		end)
		button:SetPoint("TOPLEFT", 12 + ((i - 1) % 3) * 102, -80 - math.floor((i - 1) / 3) * 28)
		self.syntaxFilters[group] = button
	end
	local listArea = CreateFrame("Frame", nil, palette)
	listArea:SetPoint("TOPLEFT", 12, -139)
	listArea:SetPoint("BOTTOMRIGHT", -12, 9)
	self.syntaxList = self:BuildPagedSyntaxList(listArea,
		"Click to add to Build a line. Drag to Build a line or directly to the macro body.",
		"No matching syntax.", function(item) self:AddSyntaxChip(item) end)

	local rack = CreateFrame("Frame", nil, panel)
	rack:SetPoint("BOTTOMLEFT", 14, 16)
	rack:SetPoint("BOTTOMRIGHT", -352, 16)
	rack:SetHeight(146)
	Card(rack, "scrim")
	SetBorderColor(rack, unpack(C.divider))
	rack:EnableMouse(true)
	rack:SetScript("OnReceiveDrag", function() self:TakeSyntaxCursor(true) end)
	rack:SetScript("OnMouseUp", function(_, key)
		if key == "LeftButton" then self:TakeSyntaxCursor(true) end
	end)
	self.syntaxRack = rack
	local title = Text(rack, 19, TEXT)
	title:SetPoint("TOPLEFT", 10, -8)
	title:SetText("Build a line")
	local clear = self:MakeButton(rack, "Clear", 73, function()
		self.syntaxChips = {}
		self:RefreshSyntaxRack()
	end)
	clear:SetPoint("TOPRIGHT", -9, -6)
	local value = self:MakeEditBox(rack, 171, 24)
	local placeholderValue = Text(value, 13, MUTED)
	placeholderValue:SetPoint("LEFT", 8, 0)
	placeholderValue:SetText("Text or number")
	value:SetMaxLetters(255)
	local function addValue()
		local input = MV.trim(value:GetText() or "")
		if input == "" then value:SetFocus(); return end
		if self:AddSyntaxChip({ name = input, text = input, role = "raw", icon = actionIconFor("Add value") }) then
			value:SetText("")
			value:ClearFocus()
		end
	end
	local add = self:MakeButton(rack, "Add value", 95, addValue)
	add:SetPoint("RIGHT", clear, "LEFT", -7, 0)
	value:SetPoint("RIGHT", add, "LEFT", -7, 0)
	value:SetScript("OnTextChanged", function(box) showIf(placeholderValue, box:GetText() == "") end)
	value:SetScript("OnEnterPressed", addValue)
	self.syntaxValue = value
	local insert = self:MakeButton(rack, "Insert into macro", 142, function()
		local result = MV:ComposeSyntaxLine(self.syntaxChips)
		if result then self:InsertSyntax({ text = result, name = "Built line", role = "line" }) end
	end)
	insert:SetPoint("BOTTOMRIGHT", -9, 8)
	Primary(insert)
	self.syntaxInsertButton = insert
	local preview = Text(rack, 14, TEXT)
	preview:SetPoint("BOTTOMLEFT", 10, 8)
	preview:SetPoint("RIGHT", insert, "LEFT", -8, 0)
	preview:SetMaxLines(2)
	self.syntaxResult = preview
	for i = 1, SYNTAX_MAX_PARTS do
		local button = self:MakeButton(rack, "", 166, function()
			if self.drag or self.dragConsumedClick then return end
			table.remove(self.syntaxChips, i)
			self:RefreshSyntaxRack()
		end)
		button:SetHeight(32)
		button:SetPoint("TOPLEFT", 9 + ((i - 1) % 5) * 173, -39 - math.floor((i - 1) / 5) * 38)
		self:BindContentDrag(button, function()
			local item = self.syntaxChips[i]
			if item then return { syntax = item, syntaxAt = i, icon = item.icon } end
		end)
		AttachTooltip(button, "Edit this line piece", { "Click to remove. Drag to reorder or drop into the macro body." })
		self.syntaxButtons[i] = button
	end
	self:ShowSyntaxPalette(true)
end

function UI:ShowSyntaxPalette(open)
	local panel, rack, body = self.syntaxPanel, self.syntaxRack, self.editorBody
	showIf(panel, open)
	showIf(rack, open)
	self.editorBodyLabel:ClearAllPoints()
	self.editorSyntaxButton:SetActive(open)
	body:ClearAllPoints()
	if open then
		self.editorBodyLabel:SetPoint("TOPLEFT", 14, -139)
		body:SetPoint("TOPLEFT", 14, -155)
		body:SetPoint("BOTTOMRIGHT", rack, "TOPRIGHT", 0, 10)
		self:RefreshSyntaxCatalog()
		self:RefreshSyntaxRack()
	else
		self.editorBodyLabel:SetPoint("TOPLEFT", 14, -139)
		body:SetPoint("TOPLEFT", 14, -155)
		body:SetPoint("BOTTOMRIGHT", -14, 16)
		self.syntaxSearch:ClearFocus()
		self.syntaxValue:ClearFocus()
	end
end

function UI:RefreshSyntaxCatalog()
	self.syntaxEntries = MV:MacroSyntaxCatalog(makerSpellbook())
	self:FilterSyntaxCatalog()
end

function UI:FilterSyntaxCatalog()
	local items = {}
	local term = (self.syntaxSearch:GetText() or ""):lower()
	for _, item in ipairs(self.syntaxEntries or {}) do
		if (self.syntaxFilter == "All" or item.group == self.syntaxFilter)
			and matches(item.name .. " " .. item.text, term) then items[#items + 1] = item end
	end
	for group, button in pairs(self.syntaxFilters) do button:SetActive(group == self.syntaxFilter) end
	self.syntaxList:SetEntries(items)
end

function UI:RefreshSyntaxRack()
	for i, button in ipairs(self.syntaxButtons) do
		local item = self.syntaxChips[i]
		showIf(button, item ~= nil)
		if item then
			button:SetLabel(item.name)
			button:SetActionIcon(item.icon or 134400)
		end
	end
	local result, hint = MV:ComposeSyntaxLine(self.syntaxChips)
	local color = result and TEXT or (#self.syntaxChips > 0 and CORAL or MUTED)
	self.syntaxResult:SetText(result or hint)
	self.syntaxResult:SetTextColor(color[1], color[2], color[3])
	self.syntaxInsertButton:SetAlpha(result and 1 or 0.45)
end

function UI:AddSyntaxChip(item, position, from)
	local chips = self.syntaxChips
	if not from and #chips >= SYNTAX_MAX_PARTS then
		self:SetStatus("This line holds ten pieces. Insert it or remove a piece to continue.", true, "blocked")
		return
	end
	position = position or #chips + 1
	if from then
		table.remove(chips, from)
		if position > from then position = position - 1 end
	end
	table.insert(chips, position, item)
	self:RefreshSyntaxRack()
	self:Feedback("select")
	return true
end

function UI:SendToSyntaxBuilder(item)
	self:SwitchTab("editor")
	if not self.syntaxPanel:IsShown() then self:ShowSyntaxPalette(true) end
	self:AddSyntaxChip(item)
end

function UI:InsertSyntax(item)
	local body = self.editorBody
	if item.role == "if" or item.role == "and" or item.role == "is" or item.role == "health" then
		self:SetStatus("Add this piece to Build a line to check its macro syntax.", true, "blocked")
		return
	end
	local draft, value = body:GetText() or "", item.text
	local position = math.max(0, math.min(tonumber(body:GetCursorPosition()) or #draft, #draft))
	if item.role == "line" or item.role == "action" or item.role == "command" then
		position = (draft:find("\n", position + 1, true) or (#draft + 1)) - 1
		if position > 0 and draft:sub(position, position) ~= "\n" then value = "\n" .. value end
	end
	if #draft + #value > 4000 then
		self:SetStatus("The draft has reached the editor limit.", true, "blocked")
		return
	end
	body:SetFocus()
	body:SetCursorPosition(position)
	body:Insert(value)
	self:UpdateEditorDraftIndicator()
	self:SetStatus("Inserted " .. item.name .. ".", false, "success")
	return true
end

function UI:TakeSyntaxCursor(intoBuilder)
	if self.drag or type(GetCursorInfo) ~= "function" then return end
	local kind, value, icon, _, scope, itemName = MV:CursorStep()
	local item
	if kind == "item" or kind == "spell" then
		local command = kind == "item" and "/use" or "/cast"
		local name = itemName or value
		item = { name = name, text = command .. " " .. value, command = command, argument = value,
			role = "action", icon = icon or actionIconFor("Pick up") }
	elseif kind == "macro" then
		local macro = MV:MakerFindMacro(value, scope)
		if macro and macro.body and macro.body ~= "" then
			item = { name = value, text = macro.body, role = "line", icon = icon }
		end
	end
	if not item then return end
	local accepted
	if intoBuilder then accepted = self:AddSyntaxChip(item)
	else accepted = self:InsertSyntax(item) end
	if accepted and type(ClearCursor) == "function" then pcall(ClearCursor) end
end

function UI:UpdateEditorHeader()
	if not self.editorHeader then return end

	if self.editorIndex then
		local macro = MV:GetMacro(self.editorIndex)
		self.editorHeader:SetText(("Editing  %s  -  slot %d"):format(macro and macro.name or "?", self.editorIndex))
	else
		self.editorHeader:SetText("New macro")
	end
end

function UI:UpdateEditorScope()
	if not self.scopeButtons then return end

	local isChar = self.editorScope == "char"
	self.scopeButtons.account:SetActive(not isChar)
	self.scopeButtons.char:SetActive(isChar)
	self.scopeNote:SetText(self.editorIndex
		and "scope is fixed once a macro exists"
		or "choose where new macros live")
end

function UI:SetEditorScope(scope)
	if self.editorIndex then
		self:SetStatus("Scope can't change on an existing macro - duplicate it instead.", true)
		return
	end
	self.editorScope = scope
	self:UpdateEditorScope()
	self:UpdateEditorDraftIndicator()
end

function UI:OpenEditorTextActions()
	local body = self.editorBody
	local text = body:GetText() or ""
	local cursor = body:GetCursorPosition() or 0
	local undo = self.editorTextUndo
	local tooltip = "#showtooltip\n" .. text
	local note = text .. (text ~= "" and text:sub(-1) ~= "\n" and "\n" or "") .. "# Note "
	local trimmed = text
	while trimmed:match("^[ \t]*\r?\n") do trimmed = trimmed:gsub("^[ \t]*\r?\n", "", 1) end
	while trimmed:match("\r?\n[ \t]*$") do trimmed = trimmed:gsub("\r?\n[ \t]*$", "", 1) end
	local endings = text:gsub("[ \t]+(\r?\n)", "%1"):gsub("[ \t]+$", "")
	local hasTooltip
	for line in text:gmatch("[^\r\n]+") do
		if line:lower():match("^%s*#showtooltip%f[%s%z]") or line:lower():match("^%s*#show%f[%s%z]") then
			hasTooltip = true
			break
		end
	end
	local function change(value, nextCursor)
		return function()
			if body:GetText() ~= text then return end
			self.editorTextUndo = { before = text, after = value, cursor = cursor }
			body:SetText(value)
			body:SetCursorPosition(math.min(#value, math.max(0, nextCursor)))
			body:SetFocus()
			self:UpdateEditorDraftIndicator()
			self:SetStatus("Macro text updated. Undo is under Text actions.")
		end
	end
	self:ShowActionMenu("Editor text actions", {
		{ label = "Copy body", icon = "layers", blocked = text == "" and "Write some macro text first.",
			run = function()
				body:SetFocus()
				body:HighlightText()
				self:SetStatus("Macro body selected. Press Ctrl+C to copy.")
			end },
		{ label = "Select name", icon = "icon-note", run = function()
			self.editorName:SetFocus()
			self.editorName:HighlightText()
		end },
		{ label = "Add tooltip line", icon = "info", blocked = hasTooltip and "This macro already has a display directive."
			or #tooltip > MV.MAX_BODY and "Free some space before adding the tooltip line.",
			run = change(tooltip, cursor + #tooltip - #text) },
		{ label = "Trim blank edges", icon = "cross", blocked = trimmed == text and "There are no blank lines at the edges.",
			run = change(trimmed, cursor - ((text:find(trimmed, 1, true) or 1) - 1)) },
		{ label = "Trim line endings", icon = "cross", blocked = endings == text and "No lines have trailing spaces.",
			run = change(endings, #(text:sub(1, cursor):gsub("[ \t]+(\r?\n)", "%1"))) },
		{ label = "Add comment line", icon = "plus", blocked = #note > MV.MAX_BODY and "Free some space before adding a note.",
			run = change(note, #note) },
		{ label = "Undo text action", icon = "reload",
			blocked = (not undo or undo.after ~= text) and "There is no recent text action to undo.",
			run = function()
				if body:GetText() ~= undo.after then return end
				self.editorTextUndo = nil
				body:SetText(undo.before)
				body:SetCursorPosition(undo.cursor)
				body:SetFocus()
				self:UpdateEditorDraftIndicator()
			end },
	}, ("%d of %d characters"):format(#text, MV.MAX_BODY))
end

function UI:UpdateEditorDraftIndicator()
	if self.editorDraftIndicator then
		local dirty = self.editorBaseline and self.editorBaseline ~= editorDraftKey(self)
		showIf(self.editorDraftIndicator, dirty)
		showIf(self.editorRevert, dirty and self.editorIndex ~= nil)
		if self.editorPrimary then
			local canPickup = self.editorIndex and not dirty
			self.editorAction = canPickup and "pickup" or "save"
			self.editorPrimary:SetLabel(canPickup and "Pick up" or (self.editorIndex and "Save changes" or "Save macro"))
			local body = self.editorBody:GetText() or ""
			local text, color
			if canPickup then text, color = "Saved. Pick up to place this macro on your bar.", MINT
			elseif #body > MV.MAX_BODY then text, color = ("Shorten by %d characters to save."):format(#body - MV.MAX_BODY), CORAL
			elseif MV.trim(body) == "" then text, color = "Type macro commands or insert a piece from Syntax.", MUTED
			else text, color = "Save the draft to use it in WoW.", MUTED end
			self.editorReadiness:SetText(text)
			self.editorReadiness:SetTextColor(color[1], color[2], color[3])
		end
	end
end

function UI:LoadEditor(index, template)
	local draft = editorDraftKey(self)
	if self.editorBaseline and self.editorBaseline ~= draft then
		local target = template or {}
		local request = string.format("%q%q%q%q%q%q", draft, tostring(index), target.name or "",
			tostring(target.icon), target.body or "", target.scope or "")
		if self.editorDiscardRequest ~= request then
			self.editorDiscardRequest = request
			self:SetStatus("Unsaved Editor changes. Repeat this action to discard the draft, or return to Editor to save it.", true, "blocked")
			return
		end
	end
	self.editorDiscardRequest = nil
	if index then
		local macro = MV:GetMacro(index)
		if not macro then
			self:SetStatus("That macro no longer exists.", true)
			return
		end
		template = macro
		self.editorIndex = index
		self.editorOriginal = macro
		self.editorScope = macro.scope
	else
		self.editorIndex = nil
		self.editorOriginal = nil
		if template then
			self.editorScope = template.scope or "account"
		else
			self.editorScope = Preference("perCharacter") and "char" or "account"
		end
	end

	local name = template and template.name or ""
	if #name > MV.MAX_NAME then name = name:sub(1, MV.MAX_NAME) end
	local body = template and template.body or ""
	local icon = template and template.icon or 134400

	self.editorName:SetText(name)
	self.editorTextUndo = nil
	self.editorIcon:SetText(tostring(icon))
	self.editorBody:SetText(body)
	self.editorBody:SetCursorPosition(0)
	self.editorBaseline = editorDraftKey(self)
	self:UpdateEditorDraftIndicator()

	self:UpdateEditorHeader()
	self:UpdateEditorScope()
	self:SwitchTab("editor")
	return true
end

function UI:NewEditor()
	if self:LoadEditor(nil, nil) then self:SetStatus("New macro.") end
end

function UI:SaveEditor()
	local name = self.editorName:GetText() or ""
	local body = self.editorBody:GetText() or ""
	local iconText = MV.trim(self.editorIcon:GetText())
	local icon = tonumber(iconText) or iconText
	if icon == "" then icon = 134400 end

	local editing = self.editorIndex ~= nil
	local index, err
	if editing then
		if not sameMacro(self.editorOriginal, MV:GetMacro(self.editorIndex)) then
			self:SetStatus("The original macro changed or moved. Copy your draft before reopening the macro.", true)
			return
		end
		index, err = MV:UpdateMacro(self.editorIndex, name, body, icon)
	else
		index, err = MV:CreateMacro(name, body, icon, self.editorScope == "char")
	end

	if not index then
		self:SetStatus(err or "Could not save the macro.", true, "blocked")
		return
	end

	self.editorIndex = index
	self.selectedMacroIndex = index

	local macro = MV:GetMacro(index)
	self.editorOriginal = macro
	self.editorBaseline = editorDraftKey(self)
	self.editorDiscardRequest = nil
	self.editorTextUndo = nil
	self:UpdateEditorDraftIndicator()
	self:SetStatus(("%s '%s' in slot %d."):format(
		editing and "Saved" or "Created",
		macro and macro.name or name,
		index
	), false, "success")

	self:UpdateEditorHeader()
	self:UpdateEditorScope()
	self:RefreshMacros()
	self:ShowMacroDetail(MV:GetMacro(index))
end

function UI:PickupEditor()
	if not self.editorIndex then
		self:SetStatus("Save the macro first, then pick it up.", true)
		return
	end
	if self.editorBaseline and self.editorBaseline ~= editorDraftKey(self) then
		self:SetStatus("Save your Editor changes before picking up the macro.", true, "blocked")
		return
	end
	if not sameMacro(self.editorOriginal, MV:GetMacro(self.editorIndex)) then
		self:SetStatus("The original macro changed or moved. Reopen it before picking it up.", true)
		return
	end

	local ok, err = MV:Pickup(self.editorIndex)
	if not ok then
		self:SetStatus(err or "Could not pick up that macro.", true)
		return
	end

	self:FinishMacroPickup(MV:GetMacro(self.editorIndex))
end

-------------------------------------------------------------------------------
-- Sheet: macros dropped into icon slots, arranged, and saved as you go
--
-- Slots remember a macro by name and scope, never by slot index: the client
-- renumbers macros whenever one is deleted, so an index would point at the
-- wrong macro a week later.
-------------------------------------------------------------------------------

local SHEET_COLUMNS = 6
local SHEET_ROWS    = 6
local SHEET_SLOTS   = SHEET_COLUMNS * SHEET_ROWS
local SHEET_ICON    = 59
local SHEET_CELL_WIDTH = SHEET_ICON
local SHEET_GAP     = 6

local function sheetKey(entry)
	return tostring(entry.scope or "account") .. "|" .. tostring(entry.name or "")
end

function UI:SheetScope()
	return MacroVaultProCharacterDB and MacroVaultProCharacterDB.sheetScope == "char" and "char" or "shared"
end

function UI:SetSheetScope(scope)
	local previous = self:SheetScope()
	if scope == previous then return end

	self:CancelDrag()
	if self.actionMenu then self.actionMenu:Hide() end
	self.sheetPlacement = nil
	self.sheetUndoByScope = self.sheetUndoByScope or {}
	self.sheetUndoByScope[previous] = self.sheetUndo
	self.sheetUndo = self.sheetUndoByScope[scope]
	self.sheet = nil

	MacroVaultProCharacterDB = MacroVaultProCharacterDB or {}
	MacroVaultProCharacterDB.sheetScope = scope
	self:SetStatus("")
	self:RefreshSheet()
	self:Feedback("select")
end

function UI:GetSheet()
	if not self.sheet then
		self.sheet = {}
		local db = self:SheetScope() == "char" and MacroVaultProCharacterDB or MacroVaultProDB
		local saved = db and db.sheet
		if type(saved) == "table" then
			for position = 1, SHEET_SLOTS do
				local entry = saved[position]
				if type(entry) == "table" and entry.name then
					self.sheet[position] = {
						name  = tostring(entry.name),
						scope = entry.scope == "char" and "char" or "account",
					}
				end
			end
		end
	end
	return self.sheet
end

function UI:CopySharedSheet()
	if self:SheetScope() ~= "char" or self:SheetCount() > 0 then return false end
	local shared = MacroVaultProDB and MacroVaultProDB.sheet
	if type(shared) ~= "table" then return false end
	local copied, skipped, count = {}, 0, 0
	local macros = self:SheetMap()
	for position = 1, SHEET_SLOTS do
		local entry = shared[position]
		if type(entry) == "table" and entry.name then
			if macros[sheetKey(entry)] then
				copied[position] = { name = entry.name, scope = entry.scope }
				count = count + 1
			else
				skipped = skipped + 1
			end
		end
	end
	if count == 0 then
		self:SetStatus("Shared has no macros available on this character.", true, "blocked")
		return false
	end
	self:CancelDrag()
	self.sheetPlacement = nil
	GameTooltip:Hide()
	self:SnapshotSheet("copying the Shared layout")
	self.sheet = copied
	self:SaveSheet()
	self:RefreshSheet()
	self:SetStatus(("Copied %d %s from Shared.%s"):format(count, count == 1 and "slot" or "slots",
		skipped > 0 and (" Skipped %d unavailable."):format(skipped) or ""), false, "success")
	return true
end

function UI:SheetCount()
	local count = 0
	for _ in pairs(self:GetSheet()) do count = count + 1 end
	return count
end

function UI:SaveSheet()
	local saved = self:CopySheet()
	if self:SheetScope() == "char" then
		MacroVaultProCharacterDB.sheet = saved
	else
		MacroVaultProDB = MacroVaultProDB or {}
		MacroVaultProDB.sheet = saved
	end
end

-- The Undo snapshot is independent from later slot changes.
function UI:CopySheet()
	local copy = {}
	for position, entry in pairs(self:GetSheet()) do
		copy[position] = { name = entry.name, scope = entry.scope }
	end
	return copy
end

function UI:SnapshotSheet(label)
	self.sheetUndo = { entries = self:CopySheet(), label = label }
end

function UI:UndoSheet()
	local undo = self.sheetUndo
	if not undo then
		self:SetStatus("Nothing to undo.")
		return false
	end

	GameTooltip:Hide()
	self.sheet = undo.entries
	self.sheetUndo = nil
	self:SaveSheet()
	self:RefreshSheet()
	self:RefreshUndoButton()
	self:SetStatus(("Undid %s."):format(undo.label), false, "success")
	return true
end

function UI:RefreshUndoButton()
	local button = self.undoButton
	if not button then return end
	button:SetAlpha(self.sheetUndo and 1 or 0.4)
end

function UI:SheetMap()
	if not self.sheetMacroMap then
		local map = {}
		for _, macro in ipairs(MV:GetMacros()) do
			local key = sheetKey(macro)
			if not map[key] then map[key] = macro end
		end
		self.sheetMacroMap = map
	end
	return self.sheetMacroMap
end

function UI:SheetMacroAt(position)
	local entry = self:GetSheet()[position]
	if not entry then return nil end
	return self:SheetMap()[sheetKey(entry)]
end

function UI:OpenSheetLayoutActions()
	local sheet, scope = self:GetSheet(), self:SheetScope()
	local missing, first = 0, nil
	local counts = self:SheetCount()
	for position = 1, SHEET_SLOTS do
		if not sheet[position] then first = first or position
		elseif not self:SheetMacroAt(position) then missing = missing + 1 end
	end
	local placement = self.sheetPlacement
	local function onLayout(fn)
		return function()
			if self:SheetScope() == scope and self:GetSheet() == sheet then fn() end
		end
	end
	self:ShowActionMenu(scope == "char" and "This character layout" or "Shared layout", {
		{ label = "First empty slot", icon = "plus",
			blocked = not first and "Every slot is filled." or not placement and "Select a macro in the list first.",
			run = onLayout(function()
				if not sheet[first] and self.sheetPlacement == placement and sameMacro(placement, MV:GetMacro(placement.index)) then
					self.sheetPlacement = nil
					self:DropOnSlot(first, { macro = placement })
				else
					self:SetStatus("Select the macro again before placing it.", true)
				end
			end) },
		{ label = "Compact", icon = "layers", blocked = counts == 0 and "There are no slots to compact.",
			run = onLayout(function() self:ArrangeSheet("compact") end) },
		{ label = "Sort A–Z", icon = "sliders", blocked = counts < 2 and "Fill at least two slots to sort.",
			run = onLayout(function() self:ArrangeSheet("sort") end) },
		{ label = self.sheetShowUnavailable and "Hide unavailable highlights" or "Show unavailable",
			icon = "eye", blocked = missing == 0 and not self.sheetShowUnavailable and "All filled slots are available.",
			run = onLayout(function()
				self.sheetShowUnavailable = not self.sheetShowUnavailable
				self:RefreshSheet()
			end) },
		{ label = "Clear unavailable", icon = "close", blocked = missing == 0 and "There are no unavailable slots.",
			run = onLayout(function()
				local targets = {}
				for position, entry in pairs(sheet) do
					if not self:SheetMacroAt(position) then targets[position] = entry end
				end
				self:ShowActionMenu("Clear unavailable slots?", {
					{ label = ("Clear %d unavailable"):format(missing), icon = "close",
						run = onLayout(function() self:ArrangeSheet("clear unavailable", targets) end) },
					{ label = "Keep layout", icon = "check", run = function() end },
				}, "Undo restores the removed slot references.")
			end) },
		{ label = "Undo", icon = "reload", blocked = not self.sheetUndo and "There is nothing to undo in this layout.",
			run = onLayout(function() self:UndoSheet() end) },
	}, ("%d filled · %d free · %d unavailable"):format(counts, SHEET_SLOTS - counts, missing))
end

function UI:ArrangeSheet(action, targets)
	local current, arranged = self:GetSheet(), {}
	for position = 1, SHEET_SLOTS do
		local entry = current[position]
		if entry then
			if action ~= "clear unavailable" then
				arranged[#arranged + 1] = entry
			elseif entry ~= targets[position] or self:SheetMacroAt(position) then
				arranged[position] = entry
			end
		end
	end
	if action == "sort" then
		table.sort(arranged, function(a, b)
			local left, right = a.name:lower(), b.name:lower()
			if left == right then return sheetKey(a) < sheetKey(b) end
			return left < right
		end)
		local sorted = arranged
		arranged = {}
		local at = 1
		for position = 1, SHEET_SLOTS do
			if current[position] then
				arranged[position] = sorted[at]
				at = at + 1
			end
		end
	end
	local changed
	for position = 1, SHEET_SLOTS do
		if current[position] ~= arranged[position] then changed = true; break end
	end
	if not changed then self:SetStatus("The layout is already up to date."); return end

	local labels = { compact = "compacting the layout", sort = "sorting the layout",
		["clear unavailable"] = "clearing unavailable slots" }
	self:CancelDrag()
	self.sheetPlacement = nil
	self:SnapshotSheet(labels[action])
	self.sheet = arranged
	self:SaveSheet()
	self:RefreshSheet()
	self:SetStatus("Layout updated. Undo restores the previous slots.", false, "success")
end

function UI:UpdateSlotBorder(slot)
	local entry = self:GetSheet()[slot.sheetSlot]
	local surface = slot.surface
	if surface then surface:SetColorTexture(unpack(C.panel)) end
	if self.sheetDropTarget == slot.sheetSlot then
		local color = self.sheetDropColor or ACCENT
		if surface then surface:SetColorTexture(color[1] * 0.27, color[2] * 0.24, color[3] * 0.38, 1) end
		SetBorderColor(slot, color[1], color[2], color[3], 1)
	elseif not entry then
		SetBorderColor(slot, unpack(C.border))
	elseif self:SheetMacroAt(slot.sheetSlot) then
		SetBorderColor(slot, unpack(C.accentLine))
	else
		-- The macro behind this slot is gone; say so with the border.
		if self.sheetShowUnavailable and surface then surface:SetColorTexture(0.37, 0.11, 0.14, 1) end
		if self.sheetShowUnavailable then SetBorderColor(slot, unpack(CORAL))
		else SetBorderColor(slot, 0.72, 0.30, 0.30, 1) end
	end
end

function UI:RefreshSheet()
	if not self.sheetSlots then return end

	if self.sheetList then
		local items = {}
		local visiblePlacement
		local term = self:SearchTerm()
		self.sheetList:SetEmptyText(term == "" and "Create a Library preset or save a macro in Editor." or "No macros match.")
		for _, macro in ipairs(MV:GetMacros()) do
			if matches(macro.name .. " " .. (macro.body or "") .. " " .. (macro.scope or ""), term) then
				items[#items + 1] = macro
				if self.sheetPlacement and self.sheetPlacement.index == macro.index
					and sameMacro(self.sheetPlacement, macro) then
					visiblePlacement = macro
				end
			end
		end
		self.sheetPlacement = visiblePlacement
		table.sort(items, function(a, b)
			if a.scope ~= b.scope then
				return a.scope == "char"
			end
			return a.name:lower() < b.name:lower()
		end)

		self.sheetList:SetItems(
			items,
			function(row, item) self:RenderMacroRow(row, item) end,
			function(item)
				self.sheetPlacement = item
				self.sheetList:SetSelected(item.key)
				self.sheetPlacementHint:SetText(("Place %s in an empty slot or replace an unavailable macro."):format(item.name))
			end,
			function(item) self:PressDrag({ macro = item }) end,
			function(item) self:BeginDrag({ macro = item }, "client") end
		)
		self.sheetList:SetSelected(self.sheetPlacement and self.sheetPlacement.key)

		if self.sheetListHeader then
			self.sheetListHeader:SetText(("Macros  %d"):format(#items))
		end
	end

	for _, slot in ipairs(self.sheetSlots) do
		local entry = self:GetSheet()[slot.sheetSlot]
		local macro = entry and self:SheetMacroAt(slot.sheetSlot)

		showIf(slot.iconRing, entry ~= nil)
		if macro then
			slot.iconRing:SetBorderColor(unpack(C.accentLine))
		elseif entry then
			slot.iconRing:SetBorderColor(0.72, 0.30, 0.30, 1)
		end
		slot.icon:SetVertexColor(1, 1, 1)
		if macro then
			slot.icon:SetTexture(macro.icon or 134400)
			slot.icon:Show()
			slot.plus:Hide()
		elseif entry then
			slot.icon:SetTexture(134400)
			slot.icon:SetVertexColor(0.55, 0.45, 0.45)
			slot.icon:Show()
			slot.plus:Hide()
		else
			slot.icon:Hide()
			slot.plus:Show()
		end
		slot.macro = macro
		self:UpdateSlotBorder(slot)
	end

	if self.sheetHeader then
		self.sheetHeader:SetText(("Macro Sheet  %d/%d"):format(self:SheetCount(), SHEET_SLOTS))
	end
	if self.sheetScopeButtons then
		local scope = self:SheetScope()
		self.sheetScopeButtons.shared:SetActive(scope == "shared")
		self.sheetScopeButtons.char:SetActive(scope == "char")
		local shared = MacroVaultProDB and MacroVaultProDB.sheet
		local canCopy = scope == "char" and self:SheetCount() == 0 and type(shared) == "table" and next(shared) ~= nil
		showIf(self.sheetCopyButton, canCopy)
		self.sheetLayoutButton:SetPoint("RIGHT", canCopy and self.sheetCopyButton or self.sheetScopeButtons.shared, "LEFT", -6, 0)
	end
	if self.sheetPlacementHint then
		self.sheetPlacementHint:SetText(self.sheetPlacement
			and ("Place %s in an empty slot or replace an unavailable macro."):format(self.sheetPlacement.name)
			or "Select or drag a macro to an empty slot.")
	end

	self:RefreshUndoButton()
end

function UI:ClearSheetSlot(position)
	local sheet = self:GetSheet()
	local entry = sheet[position]
	if not entry then return end

	GameTooltip:Hide()
	self:SnapshotSheet(("clearing slot %d - %s"):format(position, entry.name))
	sheet[position] = nil
	self:SaveSheet()
	self:RefreshSheet()
	self:SetStatus(("Cleared slot %d - %s. Undo is in this tab."):format(position, entry.name), false, "success")
end

function UI:BuildDragGhost()
	local ghost = CreateFrame("Frame", nil, UIParent)
	ghost:SetSize(SHEET_ICON, SHEET_ICON)
	ghost:SetFrameStrata("TOOLTIP")
	ghost:EnableMouse(false)

	ghost.icon = ActionSkillIcon(ghost, 134400, SHEET_ICON - 8)
	ghost.icon:SetPoint("CENTER")
	Card(ghost, "control")
	SetBorderColor(ghost, ACCENT[1], ACCENT[2], ACCENT[3], 1)
	local label = CreateFrame("Frame", nil, ghost)
	label:SetSize(210, 28)
	label:SetPoint("TOP", ghost, "BOTTOM", 0, -4)
	Paint(label, C.bg)
	Border(label, unpack(C.border))
	ghost.label = Text(label, 13, TEXT, "CENTER")
	ghost.label:SetAllPoints(label)

	ghost:Hide()
	self.dragGhost = ghost
	return ghost
end

-- Drags are tracked from the mouse button rather than from OnDragStart: press,
-- watch the pointer, and drop on release. This starts on the first pixel of
-- movement and does not rely on the client raising a drag event for the frame.
function UI:PressDrag(payload)
	-- A list row drags a macro, a maker row drags its own icon and position.
	if type(payload) ~= "table" then return end

	local x, y = GetCursorPosition()
	self.pressDrag = { payload = payload, x = x or 0, y = y or 0 }
	self:TrackDrag()
end

function UI:TrackDrag()
	local tracker = self.dragTracker
	if not tracker then
		tracker = CreateFrame("Frame", nil, UIParent)
		tracker:SetSize(1, 1)
		tracker:SetPoint("TOPLEFT")
		tracker:SetScript("OnUpdate", function(_, elapsed) UI:DragTick(elapsed) end)
		self.dragTracker = tracker
	end
	tracker:Show()
end

function UI:StopDragTracking()
	if self.dragTracker then self.dragTracker:Hide() end
end

function UI:DragTick(elapsed)
	local press = self.pressDrag
	local x, y = GetCursorPosition()

	local released = type(IsMouseButtonDown) == "function" and not IsMouseButtonDown("LeftButton")
	if press and not self.drag and not released then
		if x and y and (math.abs(x - press.x) + math.abs(y - press.y)) >= 6 then
			self.pressDrag = nil
			self:BeginDrag(press.payload, "press")
		end
	end

	if self.drag then
		self:MoveDragGhost()
		if not released and self.activeTab == "maker" and (self.drag.makerAdd or self.drag.makerStep) then
			self:ScrollMakerWhileDragging(elapsed)
		end
		self:PreviewDrag()
	end

	-- Only the clients that report the button state can be dropped here; where
	-- the global is missing, OnDragStop is what ends the drag.
	if released then
		self.pressDrag = nil
		if self.drag then self:DropDrag() end
		self:StopDragTracking()
	end
end

function UI:ScrollMakerWhileDragging(elapsed)
	local scroll, child = self.makerStepScroll, self.makerStepChild
	if not scroll or not child or not elapsed then return end
	local scale = scroll:GetEffectiveScale()
	local x, y = GetCursorPosition()
	local left, right, top, bottom = scroll:GetLeft(), scroll:GetRight(), scroll:GetTop(), scroll:GetBottom()
	if not (scale and scale > 0 and x and y and left and right and top and bottom) then return end
	x, y = x / scale, y / scale
	if x < left or x > right or y < bottom or y > top then return end
	local direction = y >= top - 14 and -1 or (y <= bottom + 14 and 1 or 0)
	if direction == 0 then return end
	local limit = math.max(0, child:GetHeight() - scroll:GetHeight())
	local offset = scroll:GetVerticalScroll() + direction * 150 * elapsed
	scroll:SetVerticalScroll(math.max(0, math.min(limit, offset)))
end

function UI:MoveDragGhost()
	local ghost = self.dragGhost
	if not ghost or not ghost:IsShown() then return end

	local root = UIParent
	if not root or not root.GetEffectiveScale then return end
	local scale = root:GetEffectiveScale()
	if not scale or scale == 0 then return end

	local x, y = GetCursorPosition()
	if not x or not y then return end

	ghost:ClearAllPoints()
	ghost:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", x / scale + 10, y / scale + 8)
end

-- Starts a drag. The payload is { macro = <macro> } from a list row, with
-- slot = <position> when the drag started on the sheet, or { icon = ...,
-- makerAdd/makerStep = ... } from the maker, which carries its icon rather than
-- a stand-in macro.
function UI:BeginDrag(payload, source)
	if type(payload) ~= "table" then return end
	if self.drag then return end
	if source then MV:CountDrag(source) end

	local ghost = self.dragGhost or self:BuildDragGhost()
	ghost.icon:SetTexture(payload.icon or (payload.macro and payload.macro.icon) or 134400)
	ghost:Show()

	self.pressDrag = nil
	self.drag = payload
	self.dragConsumedClick = true
	self:Feedback("pickup")
	if payload.makerStep and self.makerCondPopup then
		self.makerCondPopup:Hide()
		self.makerCondStep = nil
	end
	-- An OnDragStart drag can begin without the press tracker running, so make
	-- sure the ghost is being moved and the release is watched either way.
	self:TrackDrag()
	GameTooltip:Hide()
	self:MoveDragGhost()
	self:PreviewDrag()
end

function UI:SetSheetDropTarget(target, color)
	local previous = self.sheetDropTarget
	if target == previous and color == self.sheetDropColor then return end
	self.sheetDropTarget = target
	self.sheetDropColor = color
	if previous and previous ~= target then self:UpdateSlotBorder(self.sheetSlots[previous]) end
	if target then self:UpdateSlotBorder(self.sheetSlots[target]) end
end

function UI:PreviewDrag()
	local drag = self.drag
	local message = "Release outside to cancel"
	local color = MUTED
	if drag.syntax then
		local target = self:SyntaxDropTarget()
		if target == "body" then message, color = "Insert at the Editor caret", ACCENT
		elseif target == "rack" then message, color = "Place in Build a line", ACCENT
		elseif target == "tab" then message, color = "Open Editor and add piece", ACCENT
		elseif self.activeTab == "skills" or self.activeTab == "library" then message = "Drop on the Editor tab icon"
		end
	elseif drag.makerOption then
		local position = self:MakerSpellAtCursor()
		if position then
			local option = drag.makerOption
			local step = MV:GetMaker().steps[position]
			local conflict = option.condition and MV:MakerConditionConflicts(step.conditions, option.condition)
			message, color = conflict and "Conflicts with this step" or ("Apply to step %d"):format(position),
				conflict and CORAL or ACCENT
		else message = "Drop on a spell node" end
		if self.makerOptionTarget ~= position then
			self.makerOptionTarget = position
			self:RefreshMakerConditions()
		end
	elseif self.activeTab == "maker" and (drag.makerAdd or drag.makerStep) then
		local position = self:MakerInsertAt()
		local steps = #MV:GetMaker().steps
		local count = drag.makerAdd and (drag.makerAdd.count or 1) or 0
		local full = steps + count > MV.MAKER_MAX_STEPS
		local marker = self.makerDropMarker
		local unchanged = position and drag.makerStep
			and (position == drag.makerStep or position == drag.makerStep + 1)
		if position and not full and not unchanged and marker then
			marker:ClearAllPoints()
			local offset = MAKER_TREE_START + (position - 1) * MAKER_ROW_HEIGHT - 3
			marker:SetPoint("CENTER", self.makerStepChild, "TOP", 0, -offset + 7)
			marker:Show()
			color = ACCENT
			if drag.makerAdd and drag.makerAdd.kind == "block" then
				message = ("Insert %d %s at step %d"):format(count, count == 1 and "step" or "steps", position)
			else
				message = position > steps and "Drop at end" or ("Insert before step %d"):format(position)
			end
		elseif marker then
			marker:Hide()
			if position and full then
				message, color = count > 1 and ("Needs %d free slots"):format(count) or "Sequence is full", CORAL
			elseif unchanged then
				message = ("Keep step %d here"):format(drag.makerStep)
			end
		end
	elseif self.activeTab == "sheet" and drag.macro then
		local target = self:SlotAtCursor()
		if target then
			local occupied = self:GetSheet()[target]
			if target == drag.slot or (not drag.slot and occupied and sheetKey(occupied) == sheetKey(drag.macro)) then
				message = "Original slot"
			else
				local action = occupied and (drag.slot and "Swap with" or "Replace") or "Place in"
				message = ("%s slot %d"):format(action, target)
				color = occupied and C.manual or ACCENT
			end
		end
		self:SetSheetDropTarget(target, target and color)
	end
	local label = self.dragGhost.label
	if label:GetText() ~= message then
		label:SetText(message)
		label:SetTextColor(color[1], color[2], color[3])
		SetBorderColor(self.dragGhost, color[1], color[2], color[3], 1)
	end
end

function UI:SyntaxDropTarget()
	if self.activeTab == "editor" then
		if CursorOver(self.syntaxRack) then return "rack" end
		if CursorOver(self.editorBody) then return "body" end
	elseif (self.activeTab == "skills" or self.activeTab == "library") and CursorOver(self.tabs.editor.actionIcon) then
		return "tab"
	end
end

function UI:MakerSpellAtCursor()
	if self.activeTab ~= "maker" or not CursorOver(self.makerStepScroll) then return end
	local steps = MV:GetMaker().steps
	for index, step in ipairs(steps) do
		local row = self.makerRows[index]
		if MV:MakerStepHasTargeting(step) and row and (CursorOver(row.plate) or CursorOver(row.node)) then return index end
	end
end

-- The slot under the pointer, worked out from the slot rectangles. The frame
-- under the cursor is not a dependable answer once a mouse button is held.
function UI:SlotAtCursor()
	if self.activeTab ~= "sheet" then return nil end
	local slots = self.sheetSlots
	if not slots then return nil end

	local root = self.frame or UIParent
	if not root or not root.GetEffectiveScale then return nil end
	local scale = root:GetEffectiveScale()
	if not scale or scale == 0 then return nil end

	local x, y = GetCursorPosition()
	if not x or not y then return nil end
	x, y = x / scale, y / scale

	for _, slot in ipairs(slots) do
		local left, bottom = slot:GetLeft(), slot:GetBottom()
		local right, top = slot:GetRight(), slot:GetTop()
		if left and bottom and right and top
			and x >= left and x <= right and y >= bottom and y <= top then
			return slot.sheetSlot
		end
	end
	return nil
end

function UI:CancelDrag()
	local ghost = self.dragGhost
	if ghost then ghost:Hide() end
	self:StopDragTracking()
	self.pressDrag = nil
	self.drag = nil
	self:SetSheetDropTarget(nil)
	if self.makerDropMarker then self.makerDropMarker:Hide() end
	if self.makerOptionTarget then
		self.makerOptionTarget = nil
		self:RefreshMakerConditions()
	end
end

function UI:DropDrag()
	local drag = self.drag
	self:CancelDrag()
	if not drag then return end
	GameTooltip:Hide()
	if drag.makerPressDock then
		self:MakerRun("place click sequence", self.DropMakerPressOnBar, drag.makerPressDock)
		return
	end
	if drag.syntax then
		local target = self:SyntaxDropTarget()
		if target == "body" then self:InsertSyntax(drag.syntax)
		elseif target == "tab" then self:SendToSyntaxBuilder(drag.syntax)
		elseif target == "rack" then
			local position
			for index = 1, #self.syntaxChips do
				if CursorOver(self.syntaxButtons[index]) then position = index; break end
			end
			self:AddSyntaxChip(drag.syntax, position, drag.syntaxAt)
		end
		return
	end
	if drag.makerOption then
		local position = self:MakerSpellAtCursor()
		if position then self:MakerRun("drop condition", self.ApplyMakerOption, position, drag.makerOption) end
		return
	end

	-- The maker's own payloads - a macro being added to the sequence, or a step
	-- being moved inside it - belong to the sequence, never to the sheet.
	if drag.makerAdd or drag.makerStep then
		if self.activeTab == "maker" then self:MakerRun("drop", self.MakerDrop, drag) end
		return
	end

	if self.activeTab ~= "sheet" or not drag.macro then return end
	local target = self:SlotAtCursor()
	if not target then
		local focus = GetMouseFocus and GetMouseFocus()
		target = focus and focus.sheetSlot
	end
	if not target then
		self:RefreshSheet()
		self:SetStatus("Drop canceled. The sheet is unchanged.")
		return
	end

	MV:CountDrag("drops")
	self:DropOnSlot(target, drag)
end

function UI:DropOnSlot(target, drag)
	if type(target) ~= "number" or target < 1 or target > SHEET_SLOTS then return end

	local sheet = self:GetSheet()
	local existing = sheet[target]
	if drag.slot == target or (not drag.slot and existing and sheetKey(existing) == sheetKey(drag.macro)) then
		self:SetStatus(("Macro stays in slot %d."):format(target))
		return
	end
	local before = self:CopySheet()
	GameTooltip:Hide()

	if drag.slot then
		sheet[drag.slot], sheet[target] = sheet[target], sheet[drag.slot]
	else
		-- One macro, one slot: take it out of wherever it already sat.
		local key = sheetKey(drag.macro)
		for position, entry in pairs(sheet) do
			if position ~= target and sheetKey(entry) == key then
				sheet[position] = nil
				break
			end
		end
		sheet[target] = { name = drag.macro.name, scope = drag.macro.scope }
	end

	self.sheetUndo = {
		entries = before,
		label = drag.slot
			and ("moving slot %d to slot %d"):format(drag.slot, target)
			or ("placing %s in slot %d"):format(drag.macro.name, target),
	}

	self:SaveSheet()
	self:RefreshSheet()
	self:SetStatus(("Sheet saved - slot %d. Undo is in this tab."):format(target), false, "success")
end

function UI:BuildSheetPanel(panel)
	local ui = self

	-- The list and the slots share the tab on purpose: a drag has to start and
	-- finish on two things the player can see at the same time.
	local listPane = CreateFrame("Frame", nil, panel)
	listPane:SetPoint("TOPLEFT")
	listPane:SetPoint("BOTTOMLEFT")
	listPane:SetWidth(293)
	StylePane(listPane, "sidebar")

	local listHeader = Section(listPane, "Macros")
	self.searchHosts.sheet = listPane
	self.sheetListHeader = listHeader

	local inner = CreateFrame("Frame", nil, listPane)
	inner:SetPoint("TOPLEFT", 12, -83)
	inner:SetPoint("BOTTOMRIGHT", -12, 8)

	self.sheetList = self:CreateList(inner)
	self.sheetList:SetEmptyText("No macros to drag yet.")

	local sheetPane = CreateFrame("Frame", nil, panel)
	sheetPane:SetPoint("TOPLEFT", listPane, "TOPRIGHT", 12, 0)
	sheetPane:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 0)
	StylePane(sheetPane)

	local header = Section(sheetPane, "Macro Sheet")
	self.sheetHeader = header

	local character = ui:MakeButton(sheetPane, "This character", 124, function() ui:SetSheetScope("char") end)
	character:SetPoint("TOPRIGHT", -13, -8)
	AttachTooltip(character, "This character", { "Use a Sheet layout saved for this character." }, "ANCHOR_LEFT")
	local shared = ui:MakeButton(sheetPane, "Shared", 94, function() ui:SetSheetScope("shared") end)
	shared:SetPoint("RIGHT", character, "LEFT", -6, 0)
	shared:SetActionIcon(glyph("layers"))
	AttachTooltip(shared, "Shared", { "Use the Sheet layout shared across your characters." }, "ANCHOR_LEFT")
	self.sheetScopeButtons = { shared = shared, char = character }
	local copy = ui:MakeButton(sheetPane, "Copy Shared", 128, function() ui:CopySharedSheet() end)
	copy:SetPoint("RIGHT", shared, "LEFT", -6, 0)
	copy:SetActionIcon(glyph("layers"))
	AttachTooltip(copy, "Copy Shared", {
		"Fill this empty layout with Shared slots available on this character. Undo reverses the copy.",
	}, "ANCHOR_LEFT")
	copy:Hide()
	self.sheetCopyButton = copy
	local actions = ui:MakeButton(sheetPane, "Layout actions", 126, function() ui:OpenSheetLayoutActions() end)
	actions:SetPoint("RIGHT", copy, "LEFT", -6, 0)
	actions:SetActionIcon(glyph("sliders"))
	AttachTooltip(actions, "Layout actions", { "Find space, arrange macros, or review unavailable slots." })
	self.sheetLayoutButton = actions

	local grid = CreateFrame("Frame", nil, sheetPane)
	grid:SetPoint("TOP", sheetPane, "TOP", 0, -49)
	grid:SetSize(SHEET_COLUMNS * (SHEET_CELL_WIDTH + SHEET_GAP) - SHEET_GAP,
		SHEET_ROWS * (SHEET_ICON + SHEET_GAP) - SHEET_GAP)

	self.sheetSlots = {}
	for position = 1, SHEET_SLOTS do
		local column = (position - 1) % SHEET_COLUMNS
		local line   = math.floor((position - 1) / SHEET_COLUMNS)

		local slot = SkillNode(grid, SHEET_ICON, 134400)
		slot:SetPoint("TOPLEFT", column * (SHEET_CELL_WIDTH + SHEET_GAP) + (SHEET_CELL_WIDTH - SHEET_ICON) / 2,
			-line * (SHEET_ICON + SHEET_GAP))
		slot:EnableMouse(true)
		slot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		slot.sheetSlot = position

		slot.icon:SetSize(48, 48)
		slot.iconRing:SetSize(52, 52)
		slot.icon:Hide()

		local slotNumber = slot:CreateFontString(nil, "OVERLAY")
		Skin.Font(slotNumber, 15, "OUTLINE")
		slotNumber:SetPoint("TOPLEFT", 6, -5)
		slotNumber:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
		slotNumber:SetText(tostring(position))

		slot.plus = slot:CreateTexture(nil, "ARTWORK")
		Skin.SetIcon(slot.plus, glyph("plus"))
		slot.plus:SetSize(14, 14)
		slot.plus:SetPoint("CENTER")
		slot.plus:SetAlpha(0.52)

		slot:SetScript("OnMouseDown", function(self, button)
			if button ~= "LeftButton" then return end
			ui.dragConsumedClick = nil
			local macro = ui:SheetMacroAt(self.sheetSlot)
			if macro then
				ui:PressDrag({ macro = macro, slot = self.sheetSlot })
			end
		end)

		-- The client's own drag events, wired next to the press tracker so a slot
		-- drags whichever of the two the client raises.
		slot:RegisterForDrag("LeftButton")
		slot:SetScript("OnDragStart", function(self)
			local macro = ui:SheetMacroAt(self.sheetSlot)
			if macro then
				ui:BeginDrag({ macro = macro, slot = self.sheetSlot }, "client")
			end
		end)
		slot:SetScript("OnDragStop", function()
			ui:DropDrag()
		end)

		slot:SetScript("OnEnter", function(self)
			if ui.drag then return end
			local macro = ui:SheetMacroAt(self.sheetSlot)
			local entry = ui:GetSheet()[self.sheetSlot]

			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			if macro then
				GameTooltip:SetText(macro.name, 1, 1, 1, 1, true)
				GameTooltip:AddLine(("%s macro  -  slot %d"):format(
					macro.scope == "char" and "Character" or "Account", macro.index), 0.82, 0.82, 0.88, true)
				GameTooltip:AddLine(macro.body, 0.72, 0.70, 0.80, true)
				GameTooltip:AddLine("Click to select it in My macros; right-click to clear this slot.", 0.55, 0.55, 0.63, true)
			elseif entry then
				GameTooltip:SetText(entry.name, 1, 0.5, 0.45)
				GameTooltip:AddLine(entry.scope == "char" and "This character doesn’t have that macro." or "The saved macro is missing.",
					0.82, 0.82, 0.88, true)
				GameTooltip:AddLine("Select a replacement and click this slot, or right-click to clear it.", 0.82, 0.82, 0.88, true)
			else
				GameTooltip:SetText("Empty slot", 1, 1, 1)
				GameTooltip:AddLine("Drag a macro here from the list on the left.", 0.72, 0.70, 0.80, true)
			end

			GameTooltip:Show()
		end)

		slot:SetScript("OnLeave", function(self)
			GameTooltip:Hide()
			ui:UpdateSlotBorder(self)
		end)

		slot:SetScript("OnClick", function(self, button)
			if button == "RightButton" then
				ui:ClearSheetSlot(self.sheetSlot)
				return
			end
			if ui.drag or ui.dragConsumedClick then return end
			local macro = ui:SheetMacroAt(self.sheetSlot)
			local placement = ui.sheetPlacement
			if placement and not macro then
				ui.sheetPlacement = nil
				if sameMacro(placement, MV:GetMacro(placement.index)) then
					ui:DropOnSlot(self.sheetSlot, { macro = placement })
				else
					ui:RefreshSheet()
					ui:SetStatus("That macro changed. Select it again before placing it.", true)
				end
				return
			end
			if macro then ui:ShowSavedMacro(macro) end
		end)

		self.sheetSlots[position] = slot
	end

	local footer = ActionFooter(panel)
	local save = ui:MakeButton(footer, "Save layout", 110, function()
		ui:SaveSheet()
		ui:RefreshSheet()
		ui:SetStatus(("Sheet saved - %d of %d slots filled."):format(ui:SheetCount(), SHEET_SLOTS), false, "success")
	end)
	save:SetPoint("RIGHT", -108, 0)
	save:SetHeight(36)
	local placement = Text(footer, 15, MUTED)
	placement:SetPoint("LEFT", 12, 0)
	placement:SetPoint("RIGHT", save, "LEFT", -16, 0)
	self.sheetPlacementHint = placement

	-- One level back from the last clear or move. Dimmed rather than disabled, so
	-- it still explains itself when there is nothing to undo.
	local undo = ui:MakeButton(footer, "Undo", 92, function()
		ui:UndoSheet()
	end)
	undo:SetPoint("RIGHT", -8, 0)
	undo:SetHeight(36)
	undo:SetAlpha(0.4)
	undo:SetScript("OnEnter", function(self)
		local label = ui.sheetUndo and ui.sheetUndo.label
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("Undo", 1, 1, 1)
		GameTooltip:AddLine(label and ("Undo %s."):format(label) or "Nothing to undo yet.",
			0.82, 0.82, 0.88, true)
		GameTooltip:Show()
	end)
	undo:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	ui.undoButton = undo
end

-------------------------------------------------------------------------------
-- Maker: spells and macros dropped into one ordered sequence
--
-- The sequence is not a new kind of macro - the client cannot run one macro from
-- inside another. It is copied into a single body in order, which is why the tab
-- shows the exact text and the character count while it is being built, and why
-- Pick up opens a grid of macros that can be dragged to a WoW action bar.
-------------------------------------------------------------------------------

local MAKER_ICON_SIZE  = 24

-- The maker is the most mechanical tab here: it reads a client API's answer and
-- rebuilds frames under the cursor. Everything the rest of the window shares with
-- it - opening the window, switching to the tab, finishing a drag, pressing a
-- button - goes through this, so a mistake in this tab becomes a status line and
-- an entry in /mvpro errors instead of an error that keeps the window from
-- opening or a drop from finishing.
function UI:MakerRun(what, fn, ...)
	local ok, err = pcall(fn, self, ...)
	if not ok then
		self:SetStatus(("Maker %s failed - %s"):format(what, tostring(err)), true)
		MV:LogError(("maker %s: %s"):format(what, tostring(err)))
	end
	return ok
end

local function makerStepLabel(step)
	if step.kind == "spell" then
		return ("Cast %s"):format(step.value)
	end
	if step.kind == "item" then
		return "Use " .. MV:MakerItemDetails(step.value)
	end
	if step.kind == "action" then return MV:MakerStepLabel(step) .. " commands" end
	if step.kind == "pause" then return MV:MakerStepLabel(step) end
	return ("Macro  %s"):format(step.value)
end

local MAKER_ACTIONS = {
	{ name = "Wait for two presses", icon = 136106, kind = "pause", body = "2" },
	{ name = "Target an enemy", icon = 132212, body = "/targetenemy [noharm][dead]" },
	{ name = "Start auto-attack", icon = 132223, body = "/startattack [harm,nodead]" },
	{ name = "Stop casting", icon = 136243, body = "/stopcasting" },
	{ name = "Send your pet in", icon = 132242, body = "/petattack [harm,nodead]" },
	{ name = "Recall your pet", icon = 132161, body = "/petpassive\n/petfollow" },
	{ name = "Use an equipped trinket", icon = 134334, body = "/use [mod:shift] 14; 13" },
	{ name = "Use a toy or item", icon = 134414, body = "/use Hearthstone" },
	{ name = "Clear a dead target", icon = 132331, body = "/cleartarget [dead]" },
	{ name = "Cancel your aura", icon = 136090, body = "/cancelaura Ice Block" },
}

function UI:OpenMakerActionEditor(position, seed, editing)
	if self.makerShare then self.makerShare:Hide() end
	if self.makerPickupGrid then self.makerPickupGrid:Hide() end
	local frame = self.makerActionEditor
	if not frame then
		frame = CreateFrame("Frame", "MacroVaultProMakerActionFrame", self.frame)
		Skin.Floating(frame)
		frame:SetSize(480, 266)
		frame:SetPoint("CENTER")
		frame:SetFrameStrata("FULLSCREEN_DIALOG")
		frame:EnableMouse(true)
		StylePane(frame)
		tinsert(UISpecialFrames, "MacroVaultProMakerActionFrame")
		local header = Section(frame, "Action commands")
		frame.title = header
		local help = Text(frame, 13, MUTED)
		help:SetPoint("TOPLEFT", 12, -47)
		help:SetWidth(456)
		help:SetText("Write macro commands, one per line. Add targeting with WoW brackets, such as [@focus,harm].")
		local box = self:MakeEditBox(frame, 456, 113)
		box:SetMultiLine(true)
		box:SetPoint("TOPLEFT", 12, -86)
		box:SetTextInsets(8, 8, 5, 5)
		box:SetMaxLetters(MV.MAX_BODY + 1)
		frame.box = box
		local status = Text(frame, 12, MUTED)
		status:SetPoint("TOPLEFT", 12, -206)
		status:SetWidth(456)
		frame.status = status
		local function validate()
			local text = box:GetText() or ""
			local body, reason = MV:MakerActionText(text)
			status:SetText((text == "" or body) and ("%d / %d bytes"):format(#text, MV.MAX_BODY) or reason)
		end
		frame.validate = validate
		box:SetScript("OnTextChanged", validate)
		local cancel = self:MakeButton(frame, "Cancel", 85, function() frame:Hide() end)
		cancel:SetPoint("BOTTOMRIGHT", -12, 10)
		local save = self:MakeButton(frame, "Add action", 120, function()
			self:MakerRun("save action commands", function()
				if MV:GetMaker() ~= frame.maker then
					frame:Hide()
					return
				end
				local ok, reason
				if frame.editing then
					ok, reason = MV:EditMakerAction(frame.position, frame.editing, box:GetText())
				else
					ok, reason = MV:AddMakerStep("action", box:GetText(), frame.icon, frame.position)
				end
				if not ok then
					status:SetText(reason)
					return
				end
				frame:Hide()
				self.makerInsertPosition = nil
				self.makerReviewStep = frame.position
				self:RefreshMaker()
				self:RevealMakerNode(frame.position)
				self:SetStatus(frame.editing and "Updated action commands." or "Added action commands.", false, "success")
			end)
		end)
		save:SetPoint("RIGHT", cancel, "LEFT", -8, 0)
		Primary(save)
		frame.save = save
		frame:SetScript("OnHide", function() box:ClearFocus() end)
		self.makerActionEditor = frame
	end
	local maker = MV:GetMaker()
	frame.maker, frame.editing = maker, editing
	frame.position = position or (#maker.steps + 1)
	frame.icon = (editing and editing.icon) or (seed and seed.icon)
	frame.title:SetText(editing and "Edit action commands" or "New action commands")
	frame.save:SetLabel(editing and "Save action" or "Add action")
	frame:Show()
	frame.box:SetText(editing and editing.value or (seed and seed.body) or "")
	frame.validate()
	frame.box:SetFocus()
end

function UI:OpenMakerRecorder()
	local capture = MV.makerRecording
	local count = capture and #capture.steps or 0
	local active = capture and capture.active
	self:ShowActionMenu("Spell recorder", {
		{ label = active and "Stop recording" or (count > 0 and "Start a new capture" or "Start recording"),
			icon = active and "close" or "record", run = function()
				if active then
					capture.active = false
					self:SetStatus(("Recorded %d spells. Drag the capture to the tree."):format(#capture.steps))
				else
					MV:StartMakerRecording()
					self:SetStatus("Recording successful spellcasts from your character.")
				end
				self:RefreshMaker()
			end },
		{ label = "Open capture in new draft", icon = "plus",
			blocked = (active or count == 0) and "Stop a recording with at least one spell first.",
			run = function()
				if capture ~= MV.makerRecording or capture.active then return end
				local label = "Spell recording"
				local names = {}
				for _, draft in ipairs(MV:ListMakerDrafts()) do names[draft.key] = true end
				local nextCopy = 2
				while names[label:lower()] do
					label = "Spell recording " .. nextCopy
					nextCopy = nextCopy + 1
				end
				local ok, reason = MV:NameMakerDraft(label, "new")
				if not ok then return self:SetStatus(reason, true) end
				MV:InsertMakerSteps(capture.steps)
				self:FinishMakerDraftChange()
			end },
	}, active and ("Recording %d/%d successful casts"):format(count, MV.MAKER_MAX_STEPS)
		or "Cast your spells in order. A capture stops at 12 spells.")
end

function UI:BuildMakerDraftDialog()
	local dialog = CreateFrame("Frame", "MacroVaultProDraftsFrame", self.frame)
	Skin.Floating(dialog)
	dialog:SetSize(510, 408)
	dialog:SetPoint("CENTER")
	dialog:SetFrameStrata("FULLSCREEN_DIALOG")
	dialog:SetClampedToScreen(true)
	dialog:EnableMouse(true)
	dialog:Hide()
	StylePane(dialog, "sidebar")
	tinsert(UISpecialFrames, "MacroVaultProDraftsFrame")

	Section(dialog, "Maker drafts")
	local close = self:MakeButton(dialog, "Close", 26, function() dialog:Hide() end)
	close:SetPoint("TOPRIGHT", -10, -7)
	AttachTooltip(close, "Close", {})
	local hint = Text(dialog, 14, MUTED)
	hint:SetPoint("TOPLEFT", 14, -48)
	hint:SetPoint("RIGHT", -14, 0)
	hint:SetText("Named drafts are saved on this character.")

	local listHost = CreateFrame("Frame", nil, dialog)
	listHost:SetPoint("TOPLEFT", 14, -77)
	listHost:SetPoint("BOTTOMRIGHT", -14, 118)
	dialog.list = self:CreateList(listHost, 43)
	dialog.list.dragHint = "Click to open this draft."

	local input = self:MakeEditBox(dialog, 302, 30)
	input:SetPoint("BOTTOMLEFT", 14, 78)
	input:SetMaxLetters(MV.MAKER_DRAFT_NAME_LIMIT)
	dialog.input = input
	dialog.submit = self:MakeButton(dialog, "Create draft", 160, function()
		self:MakerRun("save draft name", self.CommitMakerDraftName)
	end)
	dialog.submit:SetPoint("LEFT", input, "RIGHT", 10, 0)
	Primary(dialog.submit)
	input:SetScript("OnEnterPressed", function()
		self:MakerRun("save draft name", self.CommitMakerDraftName)
	end)
	dialog.message = Text(dialog, 13, MUTED)
	dialog.message:SetPoint("BOTTOMLEFT", 14, 49)
	dialog.message:SetPoint("RIGHT", -14, 0)

	local previous
	for _, action in ipairs({
		{ "New", 72, "new", "plus" }, { "Duplicate", 101, "duplicate", "layers" },
		{ "Rename", 82, "rename", "icon-note" }, { "Versions", 101, "versions", "record" },
	}) do
		local button = self:MakeButton(dialog, action[1], action[2], function()
			if action[3] == "versions" then self:MakerRun("versions", self.OpenMakerVersions)
			else self:BeginMakerDraftName(action[3]) end
		end)
		if previous then button:SetPoint("LEFT", previous, "RIGHT", 6, 0)
		else button:SetPoint("BOTTOMLEFT", 14, 12) end
		button:SetActionIcon(glyph(action[4]))
		previous = button
		if action[3] == "rename" then dialog.rename = button end
		if action[3] == "versions" then dialog.versions = button end
	end
	dialog.remove = self:MakeButton(dialog, "Remove", 101, function()
		self:MakerRun("remove draft", self.ConfirmMakerDraftRemoval)
	end)
	dialog.remove:SetPoint("BOTTOMRIGHT", -14, 12)
	dialog:SetScript("OnHide", function() input:ClearFocus() end)
	self.makerDraftDialog = dialog
	return dialog
end

function UI:BuildMakerVersions()
	local frame = CreateFrame("Frame", "MacroVaultProMakerVersions", self.frame)
	Skin.Floating(frame)
	frame:SetSize(676, 423)
	frame:SetPoint("CENTER")
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:Hide()
	StylePane(frame, "sidebar")
	frame.title = Section(frame, "Draft versions")
	local close = self:MakeButton(frame, "Close", 28, function() frame:Hide() end)
	close:SetPoint("TOPRIGHT", -10, -7)
	AttachTooltip(close, "Close versions", {})

	local listHost = CreateFrame("Frame", nil, frame)
	listHost:SetPoint("TOPLEFT", 14, -52)
	listHost:SetSize(229, 267)
	frame.list = self:CreateList(listHost, 39)
	frame.list:SetEmptyText("Save a version to compare it here.")
	frame.list.dragHint = "Click a version to compare it with this draft."
	local preview = CreateFrame("Frame", nil, frame)
	preview:SetPoint("TOPLEFT", listHost, "TOPRIGHT", 10, 0)
	preview:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", -14, -319)
	Card(preview, "scrim")
	local _, _, setPreview = CreateBodyView(preview, 13)
	frame.setPreview = setPreview

	frame.label = self:MakeEditBox(frame, 191, 28)
	frame.label:SetPoint("BOTTOMLEFT", 14, 56)
	frame.label:SetMaxLetters(MV.MAKER_VERSION_LABEL_LIMIT)
	local function save()
		self:MakerRun("save version", function(ui)
			if frame.draft ~= MV:GetMaker() then return end
			local ok, result = MV:SaveMakerVersion(frame.label:GetText())
			if not ok then frame.notice:SetText(result); return end
			frame.label:SetText("")
			ui:RefreshMakerVersions(result)
			frame.notice:SetText("Saved this version of the open draft.")
		end)
	end
	frame.label:SetScript("OnEnterPressed", save)
	AttachTooltip(frame.label, "Version name", { "Use a name such as Dungeon opener or Before talent swap." })
	local saveButton = self:MakeButton(frame, "Save version", 123, save)
	saveButton:SetPoint("LEFT", frame.label, "RIGHT", 7, 0)
	saveButton:SetHeight(28)
	frame.save = saveButton

	frame.restore = self:MakeButton(frame, "Restore version", 149, function()
		self:MakerRun("restore version", self.ChangeMakerVersion, false)
	end)
	frame.restore:SetPoint("BOTTOMRIGHT", -14, 11)
	frame.restore:SetHeight(32)
	Primary(frame.restore)
	AttachTooltip(frame.restore, "Restore version", { "Keeps the previous draft available here. Rebuild or arm when you are ready." })
	frame.swap = self:MakeButton(frame, "Swap previous", 141, function()
		self:MakerRun("restore previous version", self.ChangeMakerVersion, true)
	end)
	frame.swap:SetPoint("RIGHT", frame.restore, "LEFT", -8, 0)
	frame.swap:SetHeight(32)
	AttachTooltip(frame.swap, "Swap previous", { "Exchange the open draft for its state before the last restore." })
	frame.remove = self:MakeButton(frame, "Remove version", 142, function()
		self:MakerRun("remove version", function(ui)
			if not frame.selected or frame.draft ~= MV:GetMaker() then return end
			if frame.removing ~= frame.selected then
				frame.removing = frame.selected
				frame.remove:SetLabel("Confirm remove")
				frame.notice:SetText("Confirm to permanently remove the selected saved version.")
				return
			end
			local ok, reason = MV:RemoveMakerVersion(frame.selected)
			ui:RefreshMakerVersions()
			frame.notice:SetText(ok and "Removed the saved version." or reason)
		end)
	end)
	frame.remove:SetPoint("BOTTOMLEFT", 14, 11)
	frame.remove:SetHeight(32)
	frame.notice = Text(frame, 13, MUTED)
	frame.notice:SetPoint("LEFT", saveButton, "RIGHT", 10, 0)
	frame.notice:SetPoint("RIGHT", -14, 0)
	frame.notice:SetMaxLines(3)
	frame:SetScript("OnHide", function() frame.label:ClearFocus() end)
	self.makerVersions = frame
	tinsert(UISpecialFrames, "MacroVaultProMakerVersions")
	return frame
end

function UI:OpenMakerVersions()
	if self.makerDraftDialog then self.makerDraftDialog:Hide() end
	local frame = self.makerVersions or self:BuildMakerVersions()
	frame.draft = MV:GetMaker()
	frame.label:SetText("")
	local _, label = MV:ActiveMakerDraft()
	frame.title:SetText("Versions · " .. label)
	frame.list:ResetScroll()
	self:RefreshMakerVersions()
	frame:Show()
	frame:Raise()
end

function UI:RefreshMakerVersions(key)
	local frame = self.makerVersions
	local items = MV:ListMakerVersions()
	frame.list:SetItems(items, function(row, item)
		row.name:SetText(item.name)
		Skin.SetIcon(row.icon, glyph("icon-note"))
		row.tag:SetText(("%d %s"):format(item.count, item.count == 1 and "step" or "steps"))
	end, function(item) self:SelectMakerVersion(item.key) end)
	self:SelectMakerVersion(key or (items[1] and items[1].key))
	showIf(frame.swap, MV:HasPreviousMakerVersion())
end

function UI:SelectMakerVersion(key)
	local frame = self.makerVersions
	frame.selected, frame.removing = key, nil
	frame.list:SetSelected(key)
	local text, changed
	if key then text, changed = MV:PreviewMakerVersion(key) end
	frame.setPreview(ColorMacroCommands(text or "Your saved version will appear alongside the changes it would make."))
	frame.restore:SetEnabled(changed == true)
	frame.remove:SetEnabled(text ~= nil)
	showIf(frame.restore, changed == true)
	showIf(frame.remove, text ~= nil)
	frame.remove:SetLabel("Remove version")
	frame.notice:SetText(text and "− Open draft  ·  + Saved version" or "Name the current draft to save a version.")
end

function UI:ChangeMakerVersion(previous)
	local frame = self.makerVersions
	if frame.draft ~= MV:GetMaker() then return end
	local ok, reason
	if previous then ok, reason = MV:SwapPreviousMakerVersion()
	else ok, reason = MV:RestoreMakerVersion(frame.selected) end
	if not ok then frame.notice:SetText(reason); return end
	self:FinishMakerDraftChange()
	self:RefreshMakerVersions(frame.selected)
	frame.notice:SetText(previous and "Swapped with the previous draft." or "Restored to the open draft. Rebuild or arm to use it.")
end

function UI:OpenMakerDrafts()
	for _, box in ipairs({ self.makerName, self.makerResetSecondsBox }) do
		if box:HasFocus() then box:ClearFocus() end
	end
	if self.makerShare then self.makerShare:Hide() end
	if self.makerBlockDialog then self.makerBlockDialog:Hide() end
	self:CancelDrag()
	GameTooltip:Hide()
	local dialog = self.makerDraftDialog or self:BuildMakerDraftDialog()
	local key = MV:ActiveMakerDraft()
	dialog.removing, dialog.naming = nil, nil
	dialog.input:Hide()
	dialog.submit:Hide()
	dialog.remove:SetLabel("Remove")
	showIf(dialog.remove, key ~= "")
	showIf(dialog.rename, key ~= "")
	dialog.message:SetText("Each draft has its own steps, settings, and saved output.")
	dialog.list:ResetScroll()
	dialog.list:SetItems(MV:ListMakerDrafts(), function(row, item)
		row.name:SetText(item.name)
		Skin.SetIcon(row.icon, glyph(item.key == "" and "layers" or "icon-note"))
		row.tag:SetText(("%d %s%s"):format(item.count, item.count == 1 and "step" or "steps",
			item.key == key and " · Open" or ""))
	end, function(item)
		self:MakerRun("switch draft", self.OpenMakerDraft, item.key)
	end)
	dialog.list:SetSelected(key)
	dialog:Show()
	dialog:Raise()
end

function UI:BeginMakerDraftName(action)
	local dialog = self.makerDraftDialog
	local _, label = MV:ActiveMakerDraft()
	dialog.removing, dialog.naming = nil, action
	dialog.remove:SetLabel("Remove")
	dialog.submit:SetLabel(action == "rename" and "Save name" or "Create draft")
	dialog.message:SetText(action == "duplicate" and "The copy needs its own macro name before building."
		or "The draft name appears here. Set the WoW macro name in the tree.")
	dialog.input:Show()
	dialog.submit:Show()
	dialog.input:SetText(action == "rename" and label or "")
	dialog.input:SetFocus()
	dialog.input:HighlightText()
end

function UI:CommitMakerDraftName()
	local dialog = self.makerDraftDialog
	if not dialog or not dialog:IsShown() or not dialog.naming then return end
	local ok, why = MV:NameMakerDraft(dialog.input:GetText(), dialog.naming)
	if not ok then dialog.message:SetText(why); return end
	if dialog.naming == "rename" then
		dialog:Hide()
		local _, label = MV:ActiveMakerDraft()
		self:SetStatus(("Renamed draft to %s."):format(label), false, "success")
	else
		self:FinishMakerDraftChange()
	end
end

function UI:OpenMakerDraft(key)
	local changed = key ~= MV:ActiveMakerDraft()
	local ok, why = MV:SwitchMakerDraft(key)
	if not ok then self.makerDraftDialog.message:SetText(why); return end
	if changed then self:FinishMakerDraftChange() else self.makerDraftDialog:Hide() end
end

function UI:ConfirmMakerDraftRemoval()
	local dialog = self.makerDraftDialog
	local key, label = MV:ActiveMakerDraft()
	if not dialog or not dialog:IsShown() or key == "" then return end
	if dialog.removing ~= key then
		dialog.removing, dialog.naming = key, nil
		dialog.input:ClearFocus()
		dialog.input:Hide()
		dialog.submit:Hide()
		dialog.remove:SetLabel("Confirm")
		dialog.message:SetText(("Remove %s? Its WoW macro stays in My macros."):format(label))
		return
	end
	local ok, why = MV:RemoveMakerDraft(key)
	if not ok then dialog.message:SetText(why); return end
	self:FinishMakerDraftChange()
	self:SetStatus(("Removed %s. Opened the shared workbench."):format(label), false, "success")
end

function UI:FinishMakerDraftChange()
	if self.makerDraftDialog then self.makerDraftDialog:Hide() end
	self.makerInsertPosition, self.makerCondStep, self.makerReviewStep = nil, nil, nil
	self.makerClearedSteps, self.makerBlockInsertion = nil, nil
	self.makerStepRemoval = nil
	self.makerCondPopup:Hide()
	self.makerStepScroll:SetVerticalScroll(0)
	self:RefreshMaker()
	local _, label = MV:ActiveMakerDraft()
	self:SetStatus(("Opened %s."):format(label), false, "success")
end

function UI:BuildMakerPanel(panel)
	local ui = self

	-- Left: the sources for new steps.
	local listPane = CreateFrame("Frame", nil, panel)
	listPane:SetPoint("TOPLEFT")
	listPane:SetPoint("BOTTOMLEFT")
	listPane:SetWidth(280)
	StylePane(listPane, "sidebar")

	local listHeader = Section(listPane, "Add steps")
	self.searchHosts.maker = listPane
	self.makerListHeader = listHeader

	local function setSource(source)
		ui.makerSource = source
		ui.makerList:ResetScroll()
		ui:RefreshMaker()
	end
	local spells = ui:MakeButton(listPane, "Spells", 80, function() setSource("spells") end)
	spells:SetPoint("TOPLEFT", 12, -46)
	spells:SetHeight(28)
	local macros = ui:MakeButton(listPane, "Macros", 86, function() setSource("macros") end)
	macros:SetPoint("LEFT", spells, "RIGHT", 4, 0)
	macros:SetHeight(28)
	local blocks = ui:MakeButton(listPane, "Blocks", 82, function() setSource("blocks") end)
	blocks:SetPoint("LEFT", macros, "RIGHT", 4, 0)
	blocks:SetHeight(28)
	self.makerSourceButtons = { macros = macros, spells = spells, blocks = blocks }

	local inner = CreateFrame("Frame", nil, listPane)
	inner:SetPoint("TOPLEFT", 12, -121)
	inner:SetPoint("BOTTOMRIGHT", -12, 8)

	local copies = CreateFrame("Frame", nil, listPane)
	copies:SetPoint("BOTTOMLEFT", 12, 8)
	copies:SetPoint("BOTTOMRIGHT", -12, 8)
	copies:SetHeight(26)
	local box = ui:MakeEditBox(copies, 40, 24)
	box:SetPoint("RIGHT")
	box:SetMaxLetters(2)
	box:SetText("1")
	box:SetScript("OnEnterPressed", function(field) field:ClearFocus() end)
	AttachTooltip(box, "Copies per drop", {
		"Set the number of times to insert the saved block. The whole insertion can be undone together.",
	})
	local copiesLabel = Text(copies, 13, MUTED)
	copiesLabel:SetPoint("LEFT")
	copiesLabel:SetText("Copies per drop")
	self.makerCopies, self.makerCopiesBox = copies, box
	self.makerListContainer = inner
	copies:Hide()

	self.makerList = self:CreateList(inner, 48)
	self.makerList:SetEmptyText("No macros yet - the Editor tab makes them.")
	self.makerList.onAlternate = function(item)
		if item.kind == "block" then ui:MakerRun("remove block", ui.OpenMakerBlockDialog, item) end
	end

	local inspector = CreateFrame("Frame", nil, panel)
	inspector:SetPoint("TOPRIGHT")
	inspector:SetPoint("BOTTOMRIGHT")
	inspector:SetWidth(358)
	Skin.Panel(inspector, nil, nil, "inset", INSPECTOR_FILL):SetColorTexture(unpack(INSPECTOR_FILL))
	self.makerInspector = inspector
	self.makerInspectorTitle = Section(inspector, "Conditions")
	local inspectorHint = Text(inspector, 15, MUTED)
	inspectorHint:SetPoint("TOPLEFT", 12, -48)
	inspectorHint:SetWidth(302)
	inspectorHint:SetText("Select a spell or item node to set its target and conditions.")
	self.makerInspectorHint = inspectorHint
	local picker = CreateFrame("Frame", nil, inspector)
	picker:SetPoint("TOPLEFT", 12, -46)
	picker:SetPoint("TOPRIGHT", -12, -46)
	picker:SetHeight(146)
	picker:Hide()
	self.makerPicker = picker
	local pickerTitle = Text(picker, 21, TEXT)
	pickerTitle:SetPoint("TOPLEFT")
	self.makerPickerTitle = pickerTitle
	local pickerHelp = Text(picker, 15, MUTED)
	pickerHelp:SetPoint("TOPLEFT", 0, -32)
	pickerHelp:SetPoint("RIGHT", 0, 0)
	pickerHelp:SetText("Choose a source, then click a row on the left. Drag an icon into the tree to choose the gap as you drop.")
	local pickerSource
	self.makerPickerSources = {}
	for _, source in ipairs({ "spells", "macros", "blocks" }) do
		local button = ui:MakeButton(picker, source:gsub("^%l", string.upper), 99, function() setSource(source) end)
		if pickerSource then button:SetPoint("LEFT", pickerSource, "RIGHT", 6, 0)
		else button:SetPoint("TOPLEFT", 0, -84) end
		pickerSource = button
		self.makerPickerSources[source] = button
	end
	local cancel = ui:MakeButton(picker, "Cancel insert", 138, function()
		ui.makerInsertPosition = nil
		ui:RefreshMaker()
	end)
	cancel:SetPoint("TOPLEFT", 0, -122)
	local pickerActions = ui:MakeButton(picker, "Actions", 113, function() setSource("actions") end)
	pickerActions:SetPoint("LEFT", cancel, "RIGHT", 8, 0)
	self.makerPickerSources.actions = pickerActions

	local pane = CreateFrame("Frame", nil, panel)
	pane:SetPoint("TOPLEFT", listPane, "TOPRIGHT", 12, 0)
	pane:SetPoint("BOTTOMRIGHT", inspector, "BOTTOMLEFT", -12, 0)
	StylePane(pane)

	local title = Section(pane, "Macro tree")
	self.makerTitle = title
	local actions = ui:MakeButton(listPane, "Actions", 85, function() setSource("actions") end)
	actions:SetPoint("TOPRIGHT", -12, -8)
	self.makerSourceButtons.actions = actions
	AttachTooltip(actions, "Action commands", { "Drag pet, item, and utility commands into the tree, or write an action." })

	-- A spell dragged out of the spellbook is never delivered to a frame, so the
	-- release is read from the cursor here.
	local drop = CreateFrame("Frame", nil, pane)
	drop:SetPoint("TOPLEFT", 12, -43)
	drop:SetPoint("TOPRIGHT", -12, -43)
	drop:SetHeight(28)
	drop:EnableMouse(true)
	Paint(drop, C.scrim)
	Border(drop, unpack(C.border))
	local dropIcon = ActionSkillIcon(drop, glyph("icon-interact"), 16)
	dropIcon:SetPoint("LEFT", 10, 0)

	local dropText = Text(drop, 13, MUTED, "CENTER")
	dropText:SetPoint("LEFT", dropIcon, "RIGHT", 8, 0)
	dropText:SetPoint("RIGHT", -10, 0)
	dropText:SetWidth(420)
	dropText:SetText("Drop a spell or item here")

	drop:SetScript("OnMouseUp", function() ui:MakerRun("add from cursor", ui.MakerTakeCursor) end)
	drop:SetScript("OnReceiveDrag", function() ui:MakerRun("add from cursor", ui.MakerTakeCursor) end)
	-- Some clients leave a spell on the cursor without delivering OnReceiveDrag.
	drop:SetScript("OnUpdate", function(target)
		if type(IsMouseButtonDown) ~= "function" then return end
		local wasPressed = target.leftWasPressed
		target.leftWasPressed = IsMouseButtonDown("LeftButton")
		if wasPressed and not target.leftWasPressed and target:IsMouseOver()
			and not ui.drag and ui:CursorHoldsSomething() then
			ui:MakerRun("add from cursor", ui.MakerTakeCursor)
		end
	end)
	drop:SetScript("OnHide", function(target) target.leftWasPressed = nil end)
	drop:SetScript("OnEnter", function() SetBorderColor(drop, ACCENT[1], ACCENT[2], ACCENT[3], 1) end)
	drop:SetScript("OnLeave", function() SetBorderColor(drop, unpack(C.border)) end)

	local settingsRule = Divider(pane, false, 12)
	settingsRule:ClearAllPoints()
	settingsRule:SetPoint("BOTTOMLEFT", 12, 112)
	settingsRule:SetPoint("BOTTOMRIGHT", -12, 112)
	local nameLabel = Text(pane, 10, MUTED)
	nameLabel:SetPoint("BOTTOMLEFT", 12, 91)
	nameLabel:SetText("NAME")

	local name = ui:MakeEditBox(pane, 150, 24)
	name:SetPoint("BOTTOMLEFT", 52, 85)
	name:SetMaxLetters(MV.MAX_NAME)
	name:SetScript("OnTextChanged", function(self)
		if ui.makerSettingName then return end
		local maker = MV:GetMaker()
		maker.name = self:GetText() or ""
		MV:SaveMaker()
		ui:RefreshMakerAction(maker, MV:ComposeMaker(maker))
	end)
	self.makerName = name

	local scope = ui:MakeButton(pane, "Account-wide", 148, function() ui:MakerRun("scope", ui.ToggleMakerScope) end)
	scope:SetPoint("LEFT", name, "RIGHT", 8, 0)
	self.makerScopeButton = scope
	AttachTooltip(scope, "Macro scope", { "Click to switch where Maker saves the built macro." })

	local iconLabel = Text(pane, 10, MUTED)
	iconLabel:SetPoint("BOTTOMLEFT", 12, 57)
	iconLabel:SetText("ICON")

	local iconRow = CreateFrame("Frame", nil, pane)
	iconRow:SetPoint("BOTTOMLEFT", 52, 51)
	iconRow:SetSize(420, MAKER_ICON_SIZE)
	self.makerIconRow = iconRow
	self.makerIconButtons = {}

	local seqLabel = Text(title:GetParent(), 13, MUTED, "RIGHT")
	seqLabel:SetPoint("RIGHT", -12, 0)
	seqLabel:SetText("0 / 12 steps")
	self.makerSeqLabel = seqLabel
	local drafts = ui:MakeButton(title:GetParent(), "Drafts", 92, function()
		ui:MakerRun("open drafts", ui.OpenMakerDrafts)
	end)
	drafts:SetPoint("RIGHT", seqLabel, "LEFT", -14, 0)
	drafts:SetActionIcon(glyph("layers"))
	title:SetPoint("RIGHT", drafts, "LEFT", -12, 0)
	title:SetWordWrap(false)
	drafts:SetScript("OnEnter", function(button)
		local _, label = MV:ActiveMakerDraft()
		GameTooltip:SetOwner(button, "ANCHOR_LEFT")
		GameTooltip:SetText("Open draft", 1, 1, 1)
		GameTooltip:AddLine(label, 0.82, 0.82, 0.88, true)
		GameTooltip:AddLine("Click to manage drafts on this character.", 0.82, 0.82, 0.88, true)
		GameTooltip:Show()
	end)
	drafts:SetScript("OnLeave", function() GameTooltip:Hide() end)
	self.makerDraftButton = drafts
	local undoStep = ui:MakeButton(title:GetParent(), "Undo", 26, function()
		ui:MakerRun("undo step removal", ui.UndoMakerStepRemoval)
	end)
	undoStep:SetPoint("RIGHT", drafts, "LEFT", -6, 0)
	AttachTooltip(undoStep, "Undo step removal", { "Restore the last removed step, with its settings." })
	undoStep:Hide()
	self.makerUndoStep = undoStep

	local counter = Text(pane, 12, MUTED, "RIGHT")
	counter:SetPoint("RIGHT", -12, 0)
	counter:SetText("0 / " .. MV.MAX_BODY)
	self.makerCounter = counter

	counter:SetScript("OnEnter", function(self)
		local problems = ui.makerProblems
		if not problems or #problems == 0 then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("This sequence needs attention", 1, 0.6, 0.5)
		for _, line in ipairs(problems) do
			GameTooltip:AddLine(line, 0.82, 0.82, 0.88, true)
		end
		GameTooltip:Show()
	end)
	counter:SetScript("OnLeave", function() GameTooltip:Hide() end)

	local scroll = CreateFrame("ScrollFrame", nil, pane)
	scroll:SetPoint("TOPLEFT", 12, -76)
	-- Keep the identity and run controls outside the scrollable tree.
	scroll:SetPoint("BOTTOMRIGHT", -12, 113)
	scroll:EnableMouseWheel(true)

	local child = CreateFrame("Frame", nil, scroll)
	child:SetSize(10, 10)
	scroll:SetScrollChild(child)
	child:EnableMouseWheel(true)
	self.makerStepScroll, self.makerStepChild = scroll, child
	self.makerGaps = {}
	local spine = child:CreateTexture(nil, "BACKGROUND")
	spine:SetWidth(1)
	spine:SetPoint("TOP", child, "TOP", 0, -22)
	spine:SetPoint("BOTTOM", child, "BOTTOM", 0, 21)
	Skin.Paint(spine, C.accentLine, "SetColorTexture")
	local start = CreateFrame("Frame", nil, child)
	start:SetSize(124, 30)
	start:SetPoint("TOP", child, "TOP", 0, -3)
	Card(start, "footer")
	SetBorderColor(start, unpack(C.divider))
	local startLabel = Text(start, 13, MUTED, "CENTER")
	startLabel:SetPoint("CENTER", 11, 0)
	startLabel:SetText("Start")
	local startIcon = start:CreateTexture(nil, "ARTWORK")
	startIcon:SetSize(14, 14)
	startIcon:SetPoint("RIGHT", startLabel, "LEFT", -5, 0)
	Skin.SetIcon(startIcon, glyph("chevron-right"))
	Skin.TintGlyph(startIcon, ACTIVE_BAR)
	local output = CreateFrame("Frame", nil, child)
	output:SetSize(145, 30)
	output:SetPoint("BOTTOM", child, "BOTTOM", 0, 4)
	Card(output, "footer")
	SetBorderColor(output, unpack(C.divider))
	local outputLabel = Text(output, 13, MUTED, "CENTER")
	outputLabel:SetPoint("CENTER")
	outputLabel:SetText("Macro output")
	local marker = CreateFrame("Frame", nil, child)
	marker:SetSize(150, 5)
	Paint(marker, ACCENT)
	local junction = CreateFrame("Frame", nil, marker)
	junction:SetSize(15, 15)
	junction:SetPoint("CENTER")
	Card(junction, "accent")
	SetBorderColor(junction, unpack(C.accentLine))
	marker:Hide()
	self.makerDropMarker = marker

	local function scrollBy(_, delta)
		local maxScroll = math.max(0, (child:GetHeight() or 0) - (scroll:GetHeight() or 0))
		local value = scroll:GetVerticalScroll() - (delta or 0) * MAKER_ROW_HEIGHT
		scroll:SetVerticalScroll(math.max(0, math.min(maxScroll, value)))
	end
	scroll:SetScript("OnMouseWheel", scrollBy)
	child:SetScript("OnMouseWheel", scrollBy)
	scroll:SetScript("OnSizeChanged", function(_, width)
		child:SetWidth(math.max(width or 10, 10))
	end)

	-- A spell released anywhere over the sequence works too, not only on the bar.
	-- A plain click here is not an add attempt, though: with an empty cursor it is
	-- just a click, and it must not report an error.
	local function addFromCursor()
		if ui:CursorHoldsSomething() then
			ui:MakerRun("add from cursor", ui.MakerTakeCursor)
		end
	end
	scroll:EnableMouse(true)
	scroll:SetScript("OnMouseUp", addFromCursor)
	child:SetScript("OnMouseUp", addFromCursor)
	scroll:SetScript("OnReceiveDrag", addFromCursor)
	child:SetScript("OnReceiveDrag", addFromCursor)

	local empty = Text(pane, 11, MUTED, "CENTER")
	empty:SetPoint("TOP", scroll, "TOP", 0, -110)
	empty:SetWidth(360)
	empty:SetText("Click + to choose your first step.")
	self.makerEmpty = empty

	-- With no macros at all the pane on the left is empty, so the empty state
	-- carries the one button that gets out of it.
	local makeOne = ui:MakeButton(pane, "Make a macro", 120, function() ui:MakerRun("new macro", ui.NewEditor) end)
	makeOne:SetPoint("TOP", scroll, "TOP", 0, -138)
	self.makerMakeButton = makeOne

	local previewCard = CreateFrame("Frame", nil, inspector)
	previewCard:SetPoint("TOPLEFT", 0, -330)
	previewCard:SetPoint("BOTTOMRIGHT")
	Skin.Panel(previewCard, nil, nil, "inset", INSPECTOR_FILL):SetColorTexture(unpack(INSPECTOR_FILL))
	local previewTitle = Section(previewCard, "Macro preview")
	self.makerPreviewTitle = previewTitle
	counter:ClearAllPoints()
	counter:SetParent(previewTitle:GetParent())
	counter:SetPoint("RIGHT", -12, 0)

	local previewBox = CreateFrame("Frame", nil, previewCard)
	previewBox:SetPoint("TOPLEFT", 12, -52)
	previewBox:SetPoint("BOTTOMRIGHT", -12, 12)
	Card(previewBox, "scrim")
	SetBorderColor(previewBox, unpack(C.border))
	local _, preview, setPreview = CreateBodyView(previewBox, 11)
	if preview.SetNonSpaceWrap then preview:SetNonSpaceWrap(true) end
	if preview.SetSpacing then preview:SetSpacing(3) end
	self.makerBodySet = setPreview

	local footer = ActionFooter(panel)
	local syntax = ui:MakeButton(footer, "Syntax", 103, function()
		ui:SwitchTab("editor")
		ui:ShowSyntaxPalette(true)
	end)
	syntax:SetPoint("LEFT", 8, 0)
	syntax:SetHeight(36)
	local saveBlock = ui:MakeButton(footer, "Save block", 126, function()
		ui:MakerRun("save block", ui.OpenMakerBlockDialog)
	end)
	saveBlock:SetPoint("LEFT", syntax, "RIGHT", 8, 0)
	saveBlock:SetHeight(36)
	local undoBlock = ui:MakeButton(footer, "Undo insert", 126, function()
		ui:MakerRun("undo block insertion", ui.UndoMakerBlockInsert)
	end)
	undoBlock:SetPoint("LEFT", saveBlock, "RIGHT", 8, 0)
	undoBlock:SetHeight(36)
	undoBlock:Hide()
	self.makerBlockUndo = undoBlock
	local build = ui:MakeButton(footer, "Build macro", 186, function()
		if ui.makerAction == "pickup" then ui:MakerRun("open pickup grid", ui.OpenMakerPickupGrid)
		elseif ui.makerAction == "review" then ui:MakerRun("review", ui.ReviewMakerProblem)
		elseif ui.makerAction == "insert" then ui:MakerRun("pick first step", ui.SelectMakerInsertion, 1)
		elseif ui.makerAction == "native" then ui:MakerRun("arm sequence", ui.ArmMakerPresses)
		elseif ui.makerAction == "gse" then ui:MakerRun("export to GSE", ui.OpenGSEExchange, "export")
		else ui:MakerRun("build", ui.BuildMaker) end
	end)
	build:SetPoint("RIGHT", -7, 0)
	build:SetHeight(36)
	Primary(build)
	self.makerPrimary = build
	build:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText(self.label:GetText(), 1, 1, 1)
		GameTooltip:AddLine(ui.makerReadiness:GetText(), 0.72, 0.70, 0.80, true)
		GameTooltip:Show()
	end)
	build:SetScript("OnLeave", function() GameTooltip:Hide() end)

	local clear = ui:MakeButton(pane, "Clear", 78, function() ui:MakerRun("clear", ui.ClearMaker) end)
	clear:SetPoint("BOTTOMLEFT", 12, 12)
	self.makerClearButton = clear

	-- The whole sequence as one line, and back in again. Sits with the other
	-- sequence-wide actions rather than on a row of its own.
	local share = ui:MakeButton(footer, "Share", 103, function() ui:MakerRun("share", ui.ShareMaker) end)
	share:SetPoint("RIGHT", build, "LEFT", -8, 0)
	self.makerShareButton = share
	local viewOutput = ui:MakeButton(footer, "View saved macro", 162, function()
		local maker = MV:GetMaker()
		local macro = MV:FindMakerOutput(maker)
		if macro then
			ui:ShowSavedMacro(macro)
		else
			ui:RefreshMaker()
			ui:SetStatus("The saved output changed. Build this draft to save it again.", true)
		end
	end)
	viewOutput:SetPoint("RIGHT", share, "LEFT", -8, 0)
	viewOutput:SetHeight(36)
	AttachTooltip(viewOutput, "View saved macro", { "Opens Maker's last saved output in My macros." }, "ANCHOR_LEFT")
	self.makerViewOutput = viewOutput
	local readiness = Text(footer, 14, MUTED)
	readiness:SetMaxLines(2)
	self.makerReadiness = readiness
	share:SetHeight(36)
	local skills = ui:MakeButton(pane, "Skills", 65, function() ui:SwitchTab("skills") end)
	skills:SetPoint("LEFT", clear, "RIGHT", 5, 0)
	share:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("Share or load a sequence", 1, 1, 1)
		GameTooltip:AddLine("One line carries every step with its target, conditions and scope, plus the name, mode and reset.",
			0.72, 0.70, 0.80, true)
		GameTooltip:AddLine("Paste a sequence to open it as a new draft or replace the current steps.",
			0.72, 0.70, 0.80, true)
		GameTooltip:Show()
	end)
	share:SetScript("OnLeave", function() GameTooltip:Hide() end)

	local mode = ui:MakeButton(pane, "Runs: priority", 130, function() ui:MakerRun("mode", ui.OpenMakerRunModes) end)
	mode:SetPoint("BOTTOMRIGHT", -12, 12)
	mode:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	mode:SetScript("OnClick", function(_, button)
		if button == "RightButton" then ui:MakerRun("switch macro mode", ui.ToggleMakerMode)
		else ui:MakerRun("run mode", ui.OpenMakerRunModes) end
	end)
	AttachTooltip(mode, "Run mode", { "Choose a WoW macro, standalone click sequence, or GSE export.",
		"Right-click to switch between Priority and Castsequence macros." })
	self.makerModeButton = mode

	-- Each spell node opens this card from its conditions branch.
	local conds = CreateFrame("Frame", nil, inspector)
	conds:SetSize(344, 279)
	conds:SetPoint("TOP", inspector, "TOP", 0, -42)
	conds:EnableMouse(true)
	conds:Hide()

	local spellPortrait = SkillNode(conds, 40, 134400, "Frame")
	spellPortrait:SetPoint("TOPLEFT", 6, -4)
	self.makerCondIcon = spellPortrait.icon
	self.makerCondHeader = Text(conds, 20, TEXT)
	self.makerCondHeader:SetPoint("LEFT", spellPortrait, "RIGHT", 12, 0)
	self.makerCondHeader:SetPoint("RIGHT", -10, 0)
	self.makerCondHeader:SetWordWrap(false)
	self.makerCondHeader:SetText("Target and conditions")

	-- The target and condition chips share the inspector and remain available together.
	Subsection(conds, "Target", 5, -53)
	local targetNames = { target = "Current", player = "Self" }
	local targetIcons = { target = "qol-target", mouseover = "move", focus = "eye",
		player = "icon-use", cursor = "cross", none = "circle" }

	self.makerTargetButtons = {}
	for i, entry in ipairs(MV.MAKER_TARGETS) do
		local column, line = (i - 1) % 3, math.floor((i - 1) / 3)
		local button = ui:MakeButton(conds, targetNames[entry.token] or entry.token:gsub("^%l", string.upper), 106, function()
			if ui.drag or ui.dragConsumedClick then return end
			ui:MakerRun("target", ui.SetMakerTarget, entry.token == "target" and "clear" or entry.token)
		end)
		button:SetPoint("TOPLEFT", 6 + column * 112, -73 - line * 31)
		button:SetHeight(27)
		button.fixedActionIcon = glyph(targetIcons[entry.token])
		button:SetActionIcon(button.fixedActionIcon)
		ui:BindContentDrag(button, function()
			return { makerOption = { target = entry.token }, icon = button.fixedActionIcon }
		end)
		button:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText("@" .. entry.token, 1, 1, 1)
			GameTooltip:AddLine(entry.label, 0.72, 0.70, 0.80, true)
			GameTooltip:AddLine(entry.token == "target"
				and "Click to use the default target. Drag to apply explicit [@target]."
				or "Click to toggle. Drag to a spell or item node to apply.", 0.72, 0.70, 0.80, true)
			GameTooltip:Show()
		end)
		button:SetScript("OnLeave", function() GameTooltip:Hide() end)
		self.makerTargetButtons[entry.token] = button
	end

	local condLabel = Subsection(conds, "Include when", 6, -147)
	local health = ui:MakeButton(conds, "Health %?", 92, function()
		ui:SetStatus("WoW macro conditions cannot compare health percentages. A spell such as Execute handles its own health requirement.")
	end)
	health:SetPoint("TOPRIGHT", -4, -143)
	health:SetHeight(20)
	AttachTooltip(health, "Health thresholds", { "WoW macros have no native health-percent condition. Use a spell that has its own requirement, or choose a modifier." }, "ANCHOR_LEFT")

	self.makerCondButtons = {}
	local conditionOrder = { harm = 0, nodead = 1, help = 2, exists = 3, combat = 4, nomod = 5,
		["mod:shift"] = 6, ["mod:ctrl"] = 7, ["mod:alt"] = 8 }
	local labels = { harm = "Hostile", help = "Friendly", nomod = "No mod", exists = "Exists", combat = "Combat" }
	local conditionIcons = { harm = "cross", nodead = "check", help = "icon-group",
		exists = "eye", combat = "bolt", nomod = "key",
		["mod:shift"] = "key", ["mod:ctrl"] = "key", ["mod:alt"] = "key" }
	for _, entry in ipairs(MV.MAKER_CONDITIONS) do
		local position = conditionOrder[entry.token]
		local column, line = position % 3, math.floor(position / 3)
		local label = labels[entry.token] or entry.label
		local button = ui:MakeButton(conds, label, 106, function()
			if ui.drag or ui.dragConsumedClick then return end
			ui:MakerRun("condition", ui.ToggleMakerCondition, entry.token)
		end)
		button:SetPoint("TOPLEFT", condLabel, "TOPLEFT", column * 112, -19 - line * 30)
		button:SetHeight(26)
		button.fixedActionIcon = glyph(conditionIcons[entry.token])
		button:SetActionIcon(button.fixedActionIcon)
		ui:BindContentDrag(button, function()
			return { makerOption = { condition = entry.token }, icon = button.fixedActionIcon }
		end)
		button.label:ClearAllPoints()
		button.label:SetPoint("LEFT", button.actionIcon, "RIGHT", 5, 0)
		button.label:SetPoint("RIGHT", -15, 0)
		button.labelReserve = 10
		button:FitSkillLabel()
		local checkmark = button:CreateTexture(nil, "OVERLAY")
		Skin.SetIcon(checkmark, glyph("check"))
		Skin.TintGlyph(checkmark, ACTIVE_BAR)
		checkmark:SetSize(13, 13)
		checkmark:SetPoint("RIGHT", -3, 0)
		checkmark:Hide()
		button.checkmark = checkmark
		button.conditionText = label
		button.condLabel = entry.label
		button:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText("[" .. entry.token .. "]", 1, 1, 1)
			GameTooltip:AddLine(entry.label, 0.72, 0.70, 0.80, true)
			GameTooltip:AddLine("Click to toggle. Drag to a spell or item node to apply.", 0.72, 0.70, 0.80, true)
			GameTooltip:Show()
		end)
		button:SetScript("OnLeave", function() GameTooltip:Hide() end)
		self.makerCondButtons[entry.token] = button
	end
	self.makerCondPopup = conds

	-- The reset choices combine, so each one is its own toggle instead of a single
	-- cycling button: target, combat, and the seconds field. All off means the body
	-- carries no reset clause at all. Only a sequence reads them, so the group dims
	-- while Runs says priority.
	local function resetTip(button, title, detail)
		button:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(title, 1, 1, 1)
			GameTooltip:AddLine(detail, 0.72, 0.70, 0.80, true)
			GameTooltip:AddLine(("Switched on now: %s."):format(MV:SequenceResetLabel()), 1, 0.82, 0, true)
			local clause = MV:ResetClause()
			GameTooltip:AddLine(clause ~= "" and ("Build macro writes " .. clause) or "Build macro writes no reset clause.",
				0.72, 0.70, 0.80, true)
			GameTooltip:AddLine("Click to switch on or off; the choices combine. Sequence mode only.",
				0.72, 0.70, 0.80, true)
			GameTooltip:Show()
		end)
		button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end

	local seconds = ui:MakeEditBox(pane, 42, 24)
	seconds:SetPoint("BOTTOMRIGHT", mode, "BOTTOMLEFT", -8, 0)
	seconds:SetMaxLetters(2)
	seconds:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	seconds:SetScript("OnEditFocusLost", function()
		ui:MakerRun("reset seconds", ui.CommitMakerResetSeconds)
	end)
	seconds:SetScript("OnEscapePressed", function(self)
		self:SetText(tostring(MV:GetMaker().resetSeconds or MV.SEQUENCE_RESET_SECONDS))
		self:ClearFocus()
	end)
	seconds:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText("Seconds before the sequence starts over", 1, 1, 1)
		GameTooltip:AddLine("Used while the button beside it is switched on.", 0.72, 0.70, 0.80, true)
		GameTooltip:Show()
	end)
	seconds:SetScript("OnLeave", function() GameTooltip:Hide() end)
	self.makerResetSecondsBox = seconds
	showIf(seconds, false)

	local secToggle = ui:MakeButton(pane, ("%ds"):format(MV.SEQUENCE_RESET_SECONDS), 62,
		function() ui:MakerRun("reset", ui.ToggleMakerResetChoice, "seconds") end)
	secToggle.fixedActionIcon = "Interface\\Icons\\INV_Misc_PocketWatch_01"
	secToggle:SetActionIcon(secToggle.fixedActionIcon)
	secToggle:SetPoint("BOTTOMRIGHT", seconds, "BOTTOMLEFT", -8, 0)
	resetTip(secToggle, "Timed reset", "Starts over after that many seconds without a press.")

	local resetCombat = ui:MakeButton(pane, "combat", 78,
		function() ui:MakerRun("reset", ui.ToggleMakerResetChoice, "combat") end)
	resetCombat:SetPoint("BOTTOMRIGHT", secToggle, "BOTTOMLEFT", -4, 0)
	resetTip(resetCombat, "Reset on combat", "Starts over when you enter combat.")

	local resetTarget = ui:MakeButton(pane, "target", 72,
		function() ui:MakerRun("reset", ui.ToggleMakerResetChoice, "target") end)
	resetTarget:SetPoint("BOTTOMRIGHT", resetCombat, "BOTTOMLEFT", -4, 0)
	resetTip(resetTarget, "Reset on target change", "Starts over when you change target.")

	self.makerResetButtons = { target = resetTarget, combat = resetCombat, seconds = secToggle }

end

function UI:RefreshMaker()
	if not self.makerStepChild then
		-- The panel failed to build; say so instead of showing a blank tab.
		if self.makerBroken then
			self:SetStatus(("Maker tab unavailable - %s"):format(self.makerBroken), true)
		end
		return
	end

	local maker = MV:GetMaker()
	local steps = maker.steps
	local spellbook
	local insertAt = self.makerInsertPosition
	if insertAt and (insertAt > #steps + 1 or #steps >= MV.MAKER_MAX_STEPS) then
		self.makerInsertPosition, insertAt = nil, nil
	end

	if self.makerList then
		local items = {}
		local term = self:SearchTerm()
		local source = self.makerSource or "macros"
		local showSpells, showBlocks, showActions = source == "spells", source == "blocks", source == "actions"
		showIf(self.makerCopies, showBlocks)
		self.makerListContainer:SetPoint("BOTTOMRIGHT", -12, showBlocks and 40 or 8)
		if self.activeTab == "maker" and self.searchPlaceholder then
			self.searchPlaceholder:SetText(showBlocks and "Search blocks"
				or showSpells and "Search spells" or showActions and "Search action commands" or SEARCH_LABELS.maker)
		end
		for label, button in pairs(self.makerSourceButtons or {}) do button:SetActive(label == source) end
		for label, button in pairs(self.makerPickerSources or {}) do button:SetActive(label == source) end
		if showBlocks then
			self.makerList:SetEmptyText(term == "" and "Use Save block to reuse steps." or "No blocks match.")
		elseif showSpells then
			self.makerList:SetEmptyText(term == "" and "No spells shown. Drag from your spellbook." or "No spells match.")
		elseif showActions then
			self.makerList:SetEmptyText("No action commands match.")
		else
			self.makerList:SetEmptyText(term == "" and "No macros yet. Create one in Editor." or "No macros match.")
		end
		self.makerList.showPayload = showBlocks or showActions
		self.makerList.dragHint = insertAt and "Click to insert at the selected +, or drag to another gap."
			or (showBlocks and "Drag the icon to insert using Copies per drop. Right-click to remove.") or nil
		local available
		if showSpells then
			local ok, spells = pcall(makerSpellbook)
			available = ok and spells or {}
			spellbook = available
		elseif showActions then
			available = {}
			for _, action in ipairs(MAKER_ACTIONS) do
				available[#available + 1] = {
					key = action.name, kind = action.kind or "action", name = action.name, icon = action.icon, text = action.body,
				}
			end
		elseif showBlocks then
			available = {}
			for key, block in pairs(MV:GetMakerBlocks()) do
				if type(block) == "table" and type(block.name) == "string"
					and type(block.steps) == "table" and #block.steps > 0 then
					local names = {}
					for _, step in ipairs(block.steps) do
						if type(step) == "table" and type(step.value) == "string" then names[#names + 1] = step.value end
					end
					available[#available + 1] = {
						kind = "block", key = key, name = block.name, count = #block.steps,
						icon = MV.MAKER_BLOCK_ICON, text = table.concat(names, "\n"),
					}
				end
			end
		else
			available = MV:GetMacros()
		end
		for _, item in ipairs(available) do
			if matches(item.name .. " " .. (item.body or item.text or "") .. " " .. (item.scope or ""), term) then
				items[#items + 1] = item
			end
		end
		table.sort(items, function(a, b) return a.name:lower() < b.name:lower() end)
		if showActions then
			table.insert(items, 1, { key = "action-editor", kind = "newAction", name = "Write an action", icon = glyph("plus") })
			local capture = MV.makerRecording
			table.insert(items, 2, { key = "record", kind = "record", name = capture and capture.active
				and ("Recording %d/%d"):format(#capture.steps, MV.MAKER_MAX_STEPS) or "Record spells", icon = glyph("record") })
			if capture and not capture.active and #capture.steps > 0 then
				local names = {}
				for _, spell in ipairs(capture.steps) do names[#names + 1] = spell.value end
				table.insert(items, 3, { key = "capture", kind = "capture", name = "Recorded spells",
					capture = capture, count = #capture.steps, icon = capture.steps[1].icon or glyph("record"),
					text = table.concat(names, "\n") })
			end
		end

		self.makerList:SetItems(
			items,
			function(row, item)
				if item.kind == "spell" or item.kind == "block" or showActions then
					row.name:SetText(item.name)
					row.icon:SetTexture(item.icon)
					row.tag:SetText(showActions and (item.kind == "newAction" and "Open command editor"
						or item.kind == "record" and "Open spell recorder"
						or item.kind == "capture" and ("%d spells · Drag to add"):format(item.count)
						or item.kind == "pause" and "Click or drag to add a pause" or "Drag to add commands")
						or item.kind == "spell" and "Spell"
						or ("%d %s"):format(item.count, item.count == 1 and "step" or "steps"))
					row.tag:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
				else
					self:RenderMacroRow(row, item)
				end
			end,
			function(item)
				local position = self.makerInsertPosition
				if item.kind == "newAction" then
					self:MakerRun("write action", self.OpenMakerActionEditor, position)
				elseif item.kind == "record" then
					self:MakerRun("spell recorder", self.OpenMakerRecorder)
				elseif item.kind == "capture" then
					self:MakerRun("insert recording", self.InsertMakerBlock, item, position or #steps + 1)
				elseif item.kind == "block" then
					self:MakerRun("insert block", self.InsertMakerBlock, item, position or #steps + 1)
				else
					self:MakerRun("add step", self.MakerAddMacro, item, false, position)
				end
			end,
			function(item)
				if item.kind == "newAction" or item.kind == "record" then return end
				-- Counted here as well as on the step rows: a macro dragged out of
				-- this pane is still a maker drag, and diag has to show it.
				MV:CountDrag("makerPress")
				self:PressDrag({ icon = item.icon, makerAdd = item })
			end,
			function(item)
				if item.kind == "newAction" or item.kind == "record" then return end
				MV:CountDrag("makerClient")
				self:BeginDrag({ icon = item.icon, makerAdd = item }, "client")
			end
		)

		if self.makerListHeader then
			self.makerListHeader:SetText(insertAt and ("Insert at step %d"):format(insertAt)
				or ("%s  %d"):format(showBlocks and "Saved blocks" or "Add steps", #items))
		end
	end

	local spellIcons
	self.makerRows = self.makerRows or {}
	for index = 1, MV.MAKER_MAX_STEPS do
		local row = self.makerRows[index] or self:CreateMakerRow(index)
		local step = steps[index]
		if row then
			if step then
				row.stepIndex = index
				local name, icon = MV:MakerStepLabel(step), step.icon
				local missingMacro
				if step.kind == "item" then
					local itemName, itemIcon = MV:MakerItemDetails(step.value)
					name, icon = itemName, icon or itemIcon
				elseif step.kind == "macro" then
					local macro = MV:MakerFindMacro(step.value, step.scope)
					missingMacro = not macro
					icon = icon or (macro and macro.icon)
				elseif step.kind == "spell" and not icon then
					if not spellIcons then
						if not spellbook then
							local ok, spells = pcall(makerSpellbook)
							spellbook = ok and spells or {}
						end
						spellIcons = {}
						for _, spell in ipairs(spellbook) do spellIcons[spell.name] = spell.icon end
					end
					icon = spellIcons[step.value]
				end
				row.stepName, row.stepIcon = name, icon
				row.number:SetText(tostring(index))
				row.icon:SetTexture(icon or (step.kind == "pause" and 136106) or (step.kind == "action" and glyph("link")) or 134400)
				local bracket = MV:MakerConditionClause(step)
				row.text:SetText(name)
				local target = step.target and step.target:gsub("^%l", string.upper) or "Current target"
				local hasInspector = MV:MakerStepHasTargeting(step)
				row.summary:SetText(step.kind == "item" and ("Item · " .. target)
					or hasInspector and target or step.kind == "action" and "Macro commands"
					or step.kind == "pause" and "Click to change the pause"
					or (step.scope == "char" and "Character macro" or "Account macro"))
				row.hasConditions = bracket ~= nil
				showIf(row.cond, hasInspector)
				showIf(row.branch, hasInspector)
				if missingMacro then
					row.text:SetTextColor(1, 0.5, 0.45)
				else
					row.text:SetTextColor(TEXT[1], TEXT[2], TEXT[3])
				end
				row:Show()
			else
				row.stepIndex = nil
				row:Hide()
			end
		end
	end
	if self.makerGaps then
		for position = 1, MV.MAKER_MAX_STEPS do
			local gap = self.makerGaps[position] or self:CreateMakerGap(position)
			showIf(gap, position <= #steps + 1 and #steps < MV.MAKER_MAX_STEPS)
			SetBorderColor(gap, ACCENT[1], ACCENT[2], ACCENT[3], position == insertAt and 1 or 0.5)
			local selected = position == insertAt
			gap.surface:SetColorTexture(unpack(selected and C.accent or C.scrim))
			Skin.TintGlyph(gap.icon, selected and C.onAccent or ACTIVE_BAR)
			gap.iconRing:SetBorderColor(unpack(selected and C.accent or C.accentLine))
		end
	end

	local treeHeight = MAKER_TREE_START + #steps * MAKER_ROW_HEIGHT + 43
	self.makerStepChild:SetHeight(#steps == 0 and math.max(treeHeight, 94) or treeHeight)
	local scroll = self.makerStepScroll
	if scroll then
		local limit = math.max(0, self.makerStepChild:GetHeight() - scroll:GetHeight())
		scroll:SetVerticalScroll(math.min(scroll:GetVerticalScroll(), limit))
	end
	if self.makerEmpty then
		showIf(self.makerEmpty, #steps == 0 and not insertAt)
	end
	showIf(self.makerMakeButton, #steps == 0 and not insertAt and #MV:GetMacros() == 0)
	showIf(self.makerPicker, insertAt ~= nil)
	self.makerInspectorTitle:SetText(insertAt and "Add a step" or "Conditions")
	if insertAt then self.makerPickerTitle:SetText(("Insert at step %d"):format(insertAt)) end

	if self.makerSeqLabel then
		self.makerSeqLabel:SetText(("%d / %d steps"):format(#steps, MV.MAKER_MAX_STEPS))
	end

	if self.makerName then
		local name = maker.name or ""
		if (self.makerName:GetText() or "") ~= name then
			self.makerSettingName = true
			self.makerName:SetText(name)
			self.makerSettingName = false
		end
	end
	if self.makerScopeButton then
		self.makerScopeButton:SetLabel(maker.scope == "char" and "This character" or "Account-wide")
	end
	if self.makerModeButton then
		self.makerModeButton:SetLabel(maker.mode == "sequence" and "Runs: sequence"
			or maker.mode == "press" and "Runs: GSE" or maker.mode == "native" and "Runs: clicks" or "Runs: priority")
	end
	if self.makerResetButtons then
		local resets = maker.resets or {}
		local live = maker.mode == "sequence"
		for key, button in pairs(self.makerResetButtons) do
			button:SetActive(resets[key] == true)
			-- Priority macros have no castsequence, so the whole group does nothing there.
			button:SetAlpha(live and 1 or 0.4)
		end
		if self.makerResetButtons.seconds then
			self.makerResetButtons.seconds:SetLabel(("%ds"):format(
				maker.resetSeconds or MV.SEQUENCE_RESET_SECONDS))
		end
	end
	if self.makerResetSecondsBox then
		local timed = (maker.resets or {}).seconds == true
		showIf(self.makerResetSecondsBox, timed)
		-- Never overwrite a number being typed.
		if timed and not self.makerResetSecondsBox:HasFocus() then
			self.makerResetSecondsBox:SetText(tostring(maker.resetSeconds or MV.SEQUENCE_RESET_SECONDS))
		end
	end
	if self.makerTitle then
		self.makerTitle:SetText(maker.name and maker.name ~= "" and maker.name or "Macro tree")
	end
	if self.makerDraftButton then
		self.makerDraftButton:SetActive(MV:ActiveMakerDraft() ~= "")
	end
	if self.makerUndoStep then
		local removal = self.makerStepRemoval
		local canUndo = removal and removal.maker == maker and removal.recipe == MV:ExportMakerString(maker)
		if not canUndo then self.makerStepRemoval = nil end
		showIf(self.makerUndoStep, canUndo)
		self.makerTitle:SetPoint("RIGHT", canUndo and self.makerUndoStep or self.makerDraftButton, "LEFT", -12, 0)
	end

	self:RefreshMakerIcons()

	local body, problems, count = self:RefreshMakerPreview(maker)
	self.makerProblems = problems
	if #steps > 0 then self.makerClearedSteps = nil end
	if self.makerClearButton then
		self.makerClearButton:SetLabel(self.makerClearedSteps and "Undo" or "Clear")
	end
	local insertion = self.makerBlockInsertion
	if insertion and insertion.recipe ~= MV:ExportMakerString(maker) then
		self.makerBlockInsertion = nil
	end
	showIf(self.makerBlockUndo, self.makerBlockInsertion ~= nil)
	self:RefreshMakerAction(maker, body, problems)
	-- With no steps the body is only the #showtooltip header, and "12 / 255" on an
	-- empty sequence reads as though something had already been added.
	local shown = #steps > 0 and body or ""
	if self.makerCounter then
		local pressMode = maker.mode == "press" or maker.mode == "native"
		self.makerCounter:SetText(pressMode and ("%d presses"):format(count or #steps)
			or ("%d / %d"):format(#shown, MV.MAX_BODY))
		if (not pressMode and #body > MV.MAX_BODY) or #problems > 0 then
			self.makerCounter:SetTextColor(1, 0.5, 0.45)
		else
			self.makerCounter:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
		end
	end

	self:RefreshMakerConditions()
end

function UI:RefreshMakerPreview(maker)
	local body, problems, first, last, count = MV:ComposeMaker(maker, self.makerCondStep or self.makerReviewStep)
	if self.makerPreviewTitle then
		self.makerPreviewTitle:SetText(maker.mode == "press" and "GSE press preview"
			or maker.mode == "native" and "Click order" or "Macro preview")
	end
	if self.makerBodySet then
		local preview = ""
		if first then
			preview = ColorMacroCommands(body:sub(1, first - 1)) .. "|cffffd77a"
				.. body:sub(first, last):gsub("|", "||") .. "|r"
				.. ColorMacroCommands(body:sub(last + 1))
		elseif #maker.steps > 0 then
			preview = ColorMacroCommands(body)
		end
		self.makerBodySet(preview)
	end
	return body, problems, count
end

-- The icon choices are the ones the sequence already carries, plus the default
-- question mark: no invented palette, and any spell you drag in brings its own.
function UI:RefreshMakerIcons()
	local row = self.makerIconRow
	if not row then return end

	local maker = MV:GetMaker()
	local icons, seen = {}, {}
	local function add(value)
		if value == nil then return end
		local key = tostring(value)
		if seen[key] then return end
		seen[key] = true
		icons[#icons + 1] = value
	end
	for index in ipairs(maker.steps) do
		local stepRow = self.makerRows[index]
		add(stepRow and stepRow.stepIcon)
	end
	add(maker.icon)
	add(134400)

	self.makerIconButtons = self.makerIconButtons or {}
	for index = 1, 15 do
		local button = self.makerIconButtons[index]
		if not button then
			button = CreateFrame("Button", nil, row)
			button:SetSize(MAKER_ICON_SIZE, MAKER_ICON_SIZE)
			button:SetPoint("TOPLEFT", (index - 1) * (MAKER_ICON_SIZE + 4), 0)
			button.icon = button:CreateTexture(nil, "ARTWORK")
			button.icon:SetAllPoints(button)
			button.icon, button.iconRing, button.iconGlow = ActionSkillIcon(button, 134400,
				MAKER_ICON_SIZE, button.icon)
			button.iconRing:SetSize(MAKER_ICON_SIZE, MAKER_ICON_SIZE)
			button:SetScript("OnClick", function(self)
				UI:MakerRun("icon", UI.ChooseMakerIcon, self.iconValue)
			end)
			button:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetText("Use this icon for the macro", 1, 1, 1)
				GameTooltip:AddLine("The sequence's own icons, plus the default question mark.",
					0.72, 0.70, 0.80, true)
				GameTooltip:Show()
			end)
			button:SetScript("OnLeave", function() GameTooltip:Hide() end)
			self.makerIconButtons[index] = button
		end

		local icon = icons[index]
		if icon then
			button.iconValue = icon
			button.icon:SetTexture(icon)
			button:Show()
			local selected = maker.icon == icon or (maker.icon == nil and index == 1)
			if selected then
				button.iconRing:SetBorderColor(unpack(C.accent))
			else
				button.iconRing:SetBorderColor(unpack(Skin.actionBorder))
			end
		else
			button.iconValue = nil
			button:Hide()
		end
	end
end

function UI:CreateMakerGap(position)
	local child = self.makerStepChild
	local gap = SkillNode(child, MAKER_GAP_SIZE, glyph("plus"))
	gap.iconRing:ClearAllPoints()
	gap.iconRing:SetAllPoints(gap)
	gap.iconRing:SetBorderColor(unpack(C.accentLine))
	gap:SetPoint("CENTER", child, "TOP",
		0, -(MAKER_TREE_START + (position - 1) * MAKER_ROW_HEIGHT - MAKER_GAP_SIZE / 2))
	gap:SetFrameLevel(child:GetFrameLevel() + 2)
	gap.icon:SetSize(12, 12)
	Skin.TintGlyph(gap.icon, ACTIVE_BAR)
	gap:SetScript("OnClick", function()
		if self:CursorHoldsSomething() then
			self:MakerRun("insert at gap", self.MakerTakeCursor, position)
			return
		end
		self:MakerRun("pick gap", self.SelectMakerInsertion, self.makerInsertPosition ~= position and position or nil)
	end)
	gap:SetScript("OnReceiveDrag", function()
		if self:CursorHoldsSomething() then self:MakerRun("insert at gap", self.MakerTakeCursor, position) end
	end)
	gap:EnableMouseWheel(true)
	gap:SetScript("OnMouseWheel", self.makerStepScroll:GetScript("OnMouseWheel"))
	AttachTooltip(gap, ("Insert at step %d"):format(position), { "Click to choose a piece, or drag an icon here." })
	self.makerGaps[position] = gap
	return gap
end

function UI:SelectMakerInsertion(position)
	self.makerInsertPosition = position
	self.makerCondStep, self.makerReviewStep = nil, nil
	self.makerCondPopup:Hide()
	self:RefreshMaker()
end

function UI:CreateMakerRow(index)
	local ui = self
	local child = self.makerStepChild
	if not child then return nil end

	local row = CreateFrame("Frame", nil, child)
	local offset = MAKER_TREE_START + (index - 1) * MAKER_ROW_HEIGHT
	row:SetHeight(MAKER_NODE_HEIGHT)
	row:SetPoint("TOPLEFT", 0, -offset)
	row:SetPoint("TOPRIGHT", 0, -offset)

	local plate = CreateFrame("Button", nil, row)
	plate:SetSize(246, MAKER_NODE_HEIGHT)
	plate:SetPoint("CENTER", row)
	Card(plate, "control")
	local tint = plate:CreateTexture(nil, "BACKGROUND", nil, 1)
	tint:SetAllPoints()
	Skin.Paint(tint, TREE_SELECTION, "SetColorTexture")
	tint:Hide()
	row.selection = tint
	local edge = plate:CreateTexture(nil, "ARTWORK")
	edge:SetPoint("TOPLEFT", 0, 0)
	edge:SetPoint("BOTTOMLEFT", 0, 0)
	edge:SetWidth(2)
	Skin.Paint(edge, C.accent, "SetColorTexture")
	edge:Hide()
	row.selectionEdge = edge
	row.plate = plate
	local node = SkillNode(plate, 44, 134400)
	node:SetPoint("LEFT", 6, 0)
	row.node, row.icon = node, node.icon
	row.number = node:CreateFontString(nil, "OVERLAY")
	Skin.Font(row.number, 14, "OUTLINE")
	row.number:SetPoint("BOTTOMRIGHT", -5, 4)
	row.number:SetTextColor(1, 1, 1)

	row.text = Text(plate, 18, TEXT)
	row.text:SetPoint("TOPLEFT", node, "TOPRIGHT", 7, -3)
	row.text:SetPoint("TOPRIGHT", plate, "TOPRIGHT", -27, -8)
	row.text:SetWordWrap(true)
	row.text:SetMaxLines(2)
	row.summary = Text(plate, 12, MUTED)
	row.summary:SetPoint("TOPLEFT", row.text, "BOTTOMLEFT", 0, -3)
	row.summary:SetPoint("TOPRIGHT", row.text, "BOTTOMRIGHT", -19, -3)
	row.summary:SetWordWrap(false)

	local cond = ui:MakeButton(row, "Conditions", 130, function()
		ui:MakerRun("conditions", ui.ToggleMakerConditions, row.stepIndex)
	end)
	cond:SetPoint("LEFT", plate, "RIGHT", 14, 0)
	cond:SetHeight(27)
	local branch = row:CreateTexture(nil, "ARTWORK")
	branch:SetHeight(2)
	branch:SetPoint("LEFT", plate, "RIGHT")
	branch:SetPoint("RIGHT", cond, "LEFT")
	Skin.Paint(branch, ACCENT, "SetColorTexture", 0.7)
	row.branch = branch
	cond:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local stepNow = row.stepIndex and MV:GetMaker().steps[row.stepIndex]
		GameTooltip:SetText("Target and conditions", 1, 1, 1)
		local bracketNow = stepNow and MV:MakerConditionClause(stepNow)
		GameTooltip:AddLine(bracketNow
			or "None - the step runs every time it is reached, on your current target.",
			0.72, 0.70, 0.80, true)
		if stepNow and stepNow.kind == "macro" then
			GameTooltip:AddLine("Set a saved macro's target or conditions in its macro text.",
				1, 0.6, 0.5, true)
		end
		GameTooltip:Show()
	end)
	cond:SetScript("OnLeave", function() GameTooltip:Hide() end)
	row.cond = cond

	local remove = ui:MakeButton(plate, "x", 22, function()
		ui:MakerRun("remove", ui.MakerRemoveStep, row.stepIndex)
	end)
	remove:SetPoint("BOTTOMRIGHT", plate, "BOTTOMRIGHT", -4, 4)
	remove:SetFrameLevel((plate:GetFrameLevel() or 0) + 2)
	remove:EnableMouse(true)
	AttachTooltip(remove, "Remove this step", { "Removes the node from the Maker draft." })

	-- Reordering uses the same press tracker as the sheet, so it works on a client
	-- that does not raise a drag event for a plain button.
	node:SetScript("OnMouseDown", function(_, button)
		if button ~= "LeftButton" or not row.stepIndex then return end
		ui.dragConsumedClick = nil
		MV:CountDrag("makerPress")
		ui:PressDrag({ icon = row.stepIcon, makerStep = row.stepIndex })
	end)
	node:RegisterForDrag("LeftButton")
	node:SetScript("OnDragStart", function()
		if not row.stepIndex then return end
		MV:CountDrag("makerClient")
		ui:BeginDrag({ icon = row.stepIcon, makerStep = row.stepIndex }, "client")
	end)
	node:SetScript("OnDragStop", function() ui:DropDrag() end)
	local function receiveStep()
		if ui:CursorHoldsSomething() then
			ui:MakerRun("add from cursor", ui.MakerTakeCursor, ui:MakerInsertAt())
		end
	end
	local function selectStep(_, button)
		if button == "RightButton" and row.stepIndex then
			ui:MakerRun("step actions", ui.OpenMakerStepActions, row.stepIndex)
			return
		end
		if ui.drag or ui.dragConsumedClick then return end
		if ui:CursorHoldsSomething() then
			ui:MakerRun("add from cursor", ui.MakerTakeCursor, ui:MakerInsertAt())
		elseif row.stepIndex then
			ui:MakerRun("select node", ui.SelectMakerNode, row.stepIndex)
		end
	end
	local function showStepTooltip(self)
		if ui.drag then return end
		local step = row.stepIndex and MV:GetMaker().steps[row.stepIndex]
		if not step then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(makerStepLabel(step), 1, 1, 1)
		local lines, why = MV:MakerStepLines(step)
		if lines then
			for _, line in ipairs(lines) do
				GameTooltip:AddLine(line, 0.72, 0.70, 0.80, true)
			end
			local action = step.kind == "macro" and "Click to open the source macro."
				or step.kind == "action" and "Click to edit commands."
				or step.kind == "pause" and "Click to set the number of presses to skip." or "Click for Conditions."
			GameTooltip:AddLine(action .. " Drag to reorder or right-click for actions.", 0.75, 0.73, 0.82, true)
		else
			GameTooltip:AddLine(why or "Unavailable.", 1, 0.5, 0.45, true)
		end
		GameTooltip:Show()
	end
	plate:SetScript("OnMouseDown", function(_, button)
		if button == "LeftButton" then ui.dragConsumedClick = nil end
	end)
	for _, button in ipairs({ node, plate }) do
		button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		button:SetScript("OnReceiveDrag", receiveStep)
		button:SetScript("OnClick", selectStep)
		button:EnableMouseWheel(true)
		button:SetScript("OnMouseWheel", self.makerStepScroll:GetScript("OnMouseWheel"))
		button:SetScript("OnEnter", showStepTooltip)
		button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end

	self.makerRows[index] = row
	return row
end

function UI:SelectMakerNode(index)
	local step = MV:GetMaker().steps[index]
	if not step then return end
	if self.makerInsertPosition then
		self.makerInsertPosition = nil
		self:RefreshMaker()
	end
	self.makerReviewStep = nil
	if step.kind == "action" then return self:OpenMakerActionEditor(index, nil, step) end
	if step.kind == "pause" then return self:OpenMakerPauseOptions(index, step) end
	if MV:MakerStepHasTargeting(step) then return self:OpenMakerConditions(index, self.makerRows[index]) end
	local macro, err = MV:MakerFindMacro(step.value, step.scope)
	if not macro then return self:SetStatus(err or "Source macro is unavailable.", true) end
	self:ShowSavedMacro(macro)
end

-- Where a dropped step or macro belongs: the row under the cursor, or the end
-- of the sequence when the cursor is over the list but not over a row.
function UI:MakerInsertAt()
	local scroll = self.makerStepScroll
	if not scroll then return nil end

	local scale = scroll:GetEffectiveScale() or (UIParent and UIParent:GetEffectiveScale()) or 1
	if not scale or scale == 0 then return nil end
	local x, y = GetCursorPosition()
	if not x or not y then return nil end
	x, y = x / scale, y / scale

	local left, bottom = scroll:GetLeft(), scroll:GetBottom()
	local right, top = scroll:GetRight(), scroll:GetTop()
	if not (left and bottom and right and top) then return nil end
	if x < left or x > right or y < bottom or y > top then return nil end

	local last = 0
	for index, row in ipairs(self.makerRows or {}) do
		if row:IsShown() then
			last = index
			local rowBottom, rowTop = row:GetBottom(), row:GetTop()
			if rowBottom and rowTop and y >= (rowTop + rowBottom) / 2 then return index end
		end
	end

	return last + 1
end

function UI:MakerDrop(drag)
	local position = self:MakerInsertAt()
	if not position then
		self:RefreshMaker()
		self:SetStatus("Drop canceled. The macro tree is unchanged.")
		return
	end
	self.makerInsertPosition = nil

	MV:CountDrag("drops")

	if drag.makerStep then
		local from = drag.makerStep
		local to = position
		-- Taking the step out first shifts everything after it down one place.
		if to > from then to = to - 1 end
		if to ~= from then
			local steps = MV:GetMaker().steps
			local selected = self.makerCondStep and steps[self.makerCondStep]
			if MV:MoveMakerStep(from, to) then
				if selected then
					for index, step in ipairs(steps) do
						if step == selected then self.makerCondStep = index; break end
					end
				end
				self.makerReviewStep = nil
				MV:CountDrag("makerDrops")
				self:SetStatus(("Step %d moved to %d."):format(from, to), false, "success")
			else
				self:SetStatus("That step is no longer available.", true, "blocked")
			end
		else
			self:SetStatus(("Step %d stays in place."):format(from))
		end
	elseif drag.makerAdd and (drag.makerAdd.kind == "block" or drag.makerAdd.kind == "capture") then
		if self:InsertMakerBlock(drag.makerAdd, position) then MV:CountDrag("makerDrops") end
		return
	elseif drag.makerAdd then
		if self:MakerAddMacro(drag.makerAdd, false, position) then MV:CountDrag("makerDrops") end
		return
	end

	self:RefreshMaker()
end

-- Whether the cursor carries something an add-from-cursor path should look at.
function UI:CursorHoldsSomething()
	if type(GetCursorInfo) ~= "function" then return false end
	local ok, kind = pcall(GetCursorInfo)
	return ok and kind ~= nil
end

function UI:MakerTakeCursor(position)
	local kind, value, icon, why, scope = MV:CursorStep()
	if not kind then
		-- An empty cursor is not a mistake: the line says what to do instead of
		-- going red, and clicking the sequence area stays silent (see the guards).
		self:SetStatus(why or "Drag a spell or item into the tree, or choose a macro on the left.", false)
		return
	end

	local ok, err = MV:AddMakerStep(kind, value, icon, position, scope)
	if not ok then
		self:SetStatus(err, true)
		return
	end

	-- The spell is still held on the cursor; releasing it here stops the next
	-- click from dropping it somewhere else as well.
	if type(ClearCursor) == "function" then pcall(ClearCursor) end

	self.makerInsertPosition = nil
	if position and self.makerCondStep and position <= self.makerCondStep then
		self.makerCondStep = self.makerCondStep + 1
	end
	self:RefreshMaker()
	self:RevealMakerNode(position or #MV:GetMaker().steps)
	local index = position or #MV:GetMaker().steps
	if kind == "item" or (position and kind == "spell") then
		self:OpenMakerConditions(index, self.makerRows[index])
	end
	self:SetStatus(makerStepLabel(MV:GetMaker().steps[index]) .. " added.", false, "success")
end

function UI:AddSelectedToMaker()
	local macro = self.selectedMacroIndex and MV:GetMacro(self.selectedMacroIndex)
	if not macro then
		self:SetStatus("Select a macro first.", true)
		return
	end
	self:MakerRun("Add to Maker", function()
		self:MakerAddMacro(macro, true)
	end)
end

function UI:MakerAddMacro(item, openMaker, position)
	if not item or not item.name then return end
	local value = (item.kind == "action" or item.kind == "pause") and item.text or item.name
	local ok, err = MV:AddMakerStep(item.kind or "macro", value, item.icon, position, item.scope)
	if not ok then
		self:SetStatus(err or "Could not add that macro.", true)
		return
	end
	self.makerInsertPosition = nil
	if position and self.makerCondStep and position <= self.makerCondStep then
		self.makerCondStep = self.makerCondStep + 1
	end
	if openMaker then
		self:SwitchTab("maker")
	else
		self:RefreshMaker()
	end
	local index = position or #MV:GetMaker().steps
	self:RevealMakerNode(index)
	if position and item.kind == "spell" then self:OpenMakerConditions(index, self.makerRows[index]) end
	self:SetStatus(position and ("Added %s at step %d."):format(item.name, index)
		or ("Added %s to the end of the sequence."):format(item.name), false, "success")
	return true
end

function UI:InsertMakerBlock(item, position)
	local capture = item.kind == "capture" and item.capture
	if capture and (capture ~= MV.makerRecording or capture.active) then
		self:SetStatus("This recording has changed. Try the current capture.", true, "blocked")
		return false
	end
	local cycles = capture and 1 or tonumber(self.makerCopiesBox:GetText())
	if not cycles then
		self:SetStatus(("Choose a whole number from 1 to %d for Copies."):format(MV.MAKER_MAX_STEPS), true, "blocked")
		return false
	end
	local ok, result
	if capture then ok, result = MV:InsertMakerSteps(capture.steps, position)
	else ok, result = MV:InsertMakerBlock(item.key, position, cycles) end
	if not ok then
		self:SetStatus(result, true, "blocked")
		return false
	end
	self.makerInsertPosition = nil
	self.makerBlockInsertion = { first = position, count = result, recipe = MV:ExportMakerString() }
	if self.makerCondStep and position <= self.makerCondStep then
		self.makerCondStep = self.makerCondStep + result
	end
	self:RefreshMaker()
	self:RevealMakerNode(position)
	self:SetStatus(("Inserted %s at step %d. Added %d %s."):format(
		item.name, position, result, result == 1 and "step" or "steps"), false, "success")
	return true
end

function UI:UndoMakerBlockInsert()
	local insertion = self.makerBlockInsertion
	if not insertion or insertion.recipe ~= MV:ExportMakerString() then
		self:RefreshMaker()
		return
	end
	local steps = MV:GetMaker().steps
	for _ = 1, insertion.count do table.remove(steps, insertion.first) end
	self.makerBlockInsertion = nil
	local selected = self.makerCondStep
	if selected and selected >= insertion.first then
		self.makerCondStep = selected >= insertion.first + insertion.count and selected - insertion.count or nil
		if not self.makerCondStep then self.makerCondPopup:Hide() end
	end
	MV:SaveMaker()
	self:RefreshMaker()
	self:SetStatus("Undid the block insertion.", false, "success")
end

function UI:RevealMakerNode(position)
	local scroll = self.makerStepScroll
	if not scroll or scroll:GetHeight() <= 0 then return end
	local bottom = MAKER_TREE_START + position * MAKER_ROW_HEIGHT
	local offset, height = scroll:GetVerticalScroll(), scroll:GetHeight()
	local top = bottom - MAKER_ROW_HEIGHT
	if top < offset then scroll:SetVerticalScroll(top)
	elseif bottom > offset + height then scroll:SetVerticalScroll(bottom - height) end
end

function UI:ChooseMakerIcon(iconValue)
	local current = MV:GetMaker()
	current.icon = iconValue
	MV:SaveMaker()
	self:RefreshMaker()
	self:SetStatus("Icon chosen - Build macro applies it.")
end

function UI:MakerRemoveStep(position)
	local maker = MV:GetMaker()
	local step = position and maker.steps[position]
	if step and MV:RemoveMakerStep(position) then
		self.makerStepRemoval = { maker = maker, position = position, step = step, recipe = MV:ExportMakerString(maker) }
		if self.makerCondPopup then self.makerCondPopup:Hide() end
		self.makerCondStep = nil
		self.makerReviewStep = nil
		self:RefreshMaker()
		self:SetStatus(("Removed step %d. Use Undo beside Drafts to restore it."):format(position))
	end
end

function UI:UndoMakerStepRemoval()
	local removal = self.makerStepRemoval
	local maker = MV:GetMaker()
	if not removal or removal.maker ~= maker or removal.recipe ~= MV:ExportMakerString(maker) then return end
	table.insert(maker.steps, removal.position, removal.step)
	self.makerStepRemoval = nil
	MV:SaveMaker()
	self:RefreshMaker()
	self:RevealMakerNode(removal.position)
	self:SetStatus("Restored the removed step.", false, "success")
end

function UI:OpenMakerStepActions(position)
	local maker = MV:GetMaker()
	local step = maker.steps[position]
	if not step then return end
	self:CancelDrag()
	local function run(label, fn)
		return function()
			if maker ~= MV:GetMaker() or maker.steps[position] ~= step then return end
			self:MakerRun(label, fn, position)
		end
	end
	local function updated(at)
		self.makerCondStep = nil
		self.makerReviewStep = nil
		self.makerCondPopup:Hide()
		self:RefreshMaker()
		self:RevealMakerNode(at)
	end
	local full = #maker.steps >= MV.MAKER_MAX_STEPS and "The tree is full. Remove a step to make room." or nil
	local targeting = MV:MakerStepHasTargeting(step)
	local noConditions = not targeting and "Edit targeting in the command text." or nil
	self:ShowActionMenu(("Step %d actions"):format(position), {
		{ label = "Move up", icon = "chevron-left", blocked = position == 1 and "This is the first step.",
			run = run("move up", function() if MV:MoveMakerStep(position, position - 1) then updated(position - 1) end end) },
		{ label = "Move down", icon = "chevron-right", blocked = position == #maker.steps and "This is the last step.",
			run = run("move down", function() if MV:MoveMakerStep(position, position + 1) then updated(position + 1) end end) },
		{ label = "Duplicate step", icon = "layers", blocked = full,
			run = run("duplicate step", function() if MV:DuplicateMakerStep(position) then updated(position + 1) end end) },
		{ label = step.kind == "action" and "Edit commands" or step.kind == "pause" and "Edit pause" or "Conditions", icon = "sliders",
			blocked = step.kind == "macro" and noConditions,
			run = run("conditions", function(ui)
				if step.kind == "action" then ui:OpenMakerActionEditor(position, nil, step)
				elseif step.kind == "pause" then ui:OpenMakerPauseOptions(position, step)
				else ui:OpenMakerConditions(position, ui.makerRows[position]) end
			end) },
		{ label = "Reset targeting", icon = "reload", blocked = noConditions or
			(not step.target and not step.conditions and "This step already uses default targeting."),
			run = run("reset targeting", function() MV:ResetMakerStepTargeting(position); self:RefreshMaker() end) },
		{ label = "Insert after", icon = "plus", blocked = full,
			run = run("insert after", function(ui) ui:SelectMakerInsertion(position + 1) end) },
		{ label = "Remove step", icon = "close", run = run("remove step", self.MakerRemoveStep) },
	}, makerStepLabel(step))
end

function UI:OpenMakerPauseOptions(position, step)
	local draft = MV:GetMaker()
	local choices = {}
	for _, count in ipairs({ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 }) do
		local value = tostring(count)
		local label = MV:MakerStepLabel({ kind = "pause", value = value })
		choices[#choices + 1] = { label = label .. (step.value == value and " (active)" or ""), icon = "hourglass",
			run = function() self:MakerRun("change pause", function(ui)
				if MV:GetMaker() ~= draft or draft.steps[position] ~= step then return end
				step.value = value
				MV:SaveMaker()
				ui:RefreshMaker()
				ui:SetStatus(("Step %d · %s"):format(position, label), false, "success")
			end) end }
	end
	self:ShowActionMenu("Pause length", choices, "A pause uses clicks without executing an action.")
end

function UI:OpenMakerRunModes()
	local maker = MV:GetMaker()
	local choices = {
		{ "priority", "Priority macro", "layers", "WoW tries the steps in order on every press." },
		{ "sequence", "Castsequence macro", "icon-skill", "WoW advances after the current spell or item succeeds." },
		{ "native", "Click sequence", "bolt", "Arm a movable icon. Each click advances one prepared action." },
		{ "press", "GSE sequence", "link", "Export one action per press for use in GSE." },
	}
	local actions = {}
	for _, choice in ipairs(choices) do
		local mode, label, icon, tip = unpack(choice)
		actions[#actions + 1] = { label = label .. (mode == maker.mode and " (active)" or ""),
			icon = icon, tip = tip, run = function() self:MakerRun("set run mode", function(ui)
				MV:SetMakerMode(mode)
				ui:RefreshMaker()
				ui:SetStatus(tip)
			end) end }
	end
	if maker.mode == "native" then
		actions[#actions + 1] = { label = "Cycle settings", icon = "sliders",
			tip = "Change click order, loop copies, and pause presses.",
			run = function() self:MakerRun("cycle settings", self.OpenMakerCycleSettings) end }
	end
	self:ShowActionMenu("Run mode", actions, "Switch how the tree runs. Your steps stay in place.")
end

function UI:ToggleMakerMode()
	MV:ToggleMakerMode()
	self:RefreshMaker()
	local mode = MV:GetMaker().mode
	self:SetStatus(mode == "sequence"
		and "Sequence advances to the next spell or item after the current action succeeds."
		or "Priority tries the steps in order. It accepts spells, items, and macros.")
end

function UI:OpenMakerCycleSettings()
	local maker = MV:GetMaker()
	local frame = self.makerCycleSettings
	if not frame then
		frame = CreateFrame("Frame", "MacroVaultProCycleSettings", self.frame)
		Skin.Floating(frame)
		frame:SetSize(402, 266)
		frame:SetPoint("CENTER")
		frame:SetFrameStrata("FULLSCREEN_DIALOG")
		frame:EnableMouse(true)
		StylePane(frame, "sidebar")
		Section(frame, "Click sequence settings")
		local close = self:MakeButton(frame, "Close", 28, function() frame:Hide() end)
		close:SetPoint("TOPRIGHT", -10, -7)
		frame.orders = {}
		local labels = { "Sequential", "Priority", "Reverse priority" }
		for index, order in ipairs(MV.GSE_ORDERS) do
			local chip = self:MakeButton(frame, labels[index], 119, function()
				frame.order = order
				for value, button in pairs(frame.orders) do button:SetActive(value == order) end
			end)
			chip:SetPoint("TOPLEFT", 13 + (index - 1) * 125, -54)
			frame.orders[order] = chip
		end
		local copiesLabel = Text(frame, 13, TEXT)
		copiesLabel:SetPoint("TOPLEFT", 13, -104)
		copiesLabel:SetText("Loop copies (1–20)")
		frame.copies = self:MakeEditBox(frame, 55, 25)
		frame.copies:SetPoint("TOPRIGHT", -15, -100)
		frame.copies:SetMaxLetters(2)
		local pauseLabel = Text(frame, 13, TEXT)
		pauseLabel:SetPoint("TOPLEFT", 13, -140)
		pauseLabel:SetText("Pause after each cycle (0 or 2–12 presses)")
		frame.pause = self:MakeEditBox(frame, 55, 25)
		frame.pause:SetPoint("TOPRIGHT", -15, -136)
		frame.pause:SetMaxLetters(2)
		frame.combat = self:MakeButton(frame, "Reset after combat", 190, function()
			frame.combatReset = not frame.combatReset
			frame.combat:SetActive(frame.combatReset)
		end)
		frame.combat:SetPoint("TOPLEFT", 13, -178)
		AttachTooltip(frame.combat, "Reset after combat", { "Start at press 1 after you leave combat." })
		frame.note = Text(frame, 12, MUTED)
		frame.note:SetPoint("BOTTOMLEFT", 13, 16)
		frame.note:SetWidth(268)
		local save = self:MakeButton(frame, "Apply", 92, function()
			self:MakerRun("save cycle settings", function(ui)
				if frame.maker ~= MV:GetMaker() then frame:Hide(); return end
				local copies, pause = tonumber(frame.copies:GetText()), tonumber(frame.pause:GetText())
				local options = MV:ReadMakerGSEOptions({ order = frame.order, copies = copies, pause = pause })
				if copies ~= options.copies or pause ~= options.pause then
					frame.note:SetText("Use the press counts shown above.")
					return
				end
				frame.maker.gse = options
				frame.maker.resets.combat = frame.combatReset or nil
				MV:SaveMaker()
				frame:Hide()
				ui:RefreshMaker()
				ui:SetStatus("Updated the click order. Arm the sequence to play it.", false, "success")
			end)
		end)
		save:SetPoint("BOTTOMRIGHT", -13, 12)
		Primary(save)
		self.makerCycleSettings = frame
		tinsert(UISpecialFrames, "MacroVaultProCycleSettings")
	end
	local options = MV:ReadMakerGSEOptions(maker.gse)
	frame.maker, frame.order = maker, options.order
	frame.combatReset = maker.resets.combat == true
	frame.combat:SetActive(frame.combatReset)
	for order, chip in pairs(frame.orders) do chip:SetActive(order == options.order) end
	frame.copies:SetText(tostring(options.copies))
	frame.pause:SetText(tostring(options.pause))
	frame.note:SetText("Each press advances the sequence.")
	frame:Show()
	frame:Raise()
end

function UI:BuildMakerPressDock()
	local dock = CreateFrame("Frame", "MacroVaultProPressDock", UIParent)
	Skin.Floating(dock)
	dock:SetSize(270, 132)
	dock:SetPoint("CENTER", UIParent, "CENTER", 0, -185)
	dock:SetFrameStrata("FULLSCREEN_DIALOG")
	dock:SetClampedToScreen(true)
	dock:SetMovable(true)
	dock:Hide()
	StylePane(dock, "sidebar")

	local grip = CreateFrame("Frame", nil, dock)
	grip:SetPoint("TOPLEFT", 10, -4)
	grip:SetPoint("TOPRIGHT", -43, -4)
	grip:SetHeight(27)
	grip:EnableMouse(true)
	grip:RegisterForDrag("LeftButton")
	grip:SetScript("OnDragStart", function()
		if not (InCombatLockdown and InCombatLockdown()) then
			dock.moving = true
			dock:StartMoving()
		end
	end)
	grip:SetScript("OnDragStop", function()
		if dock.moving then
			dock.moving = nil
			dock:StopMovingOrSizing()
		end
	end)
	dock.title = Text(grip, 14, TEXT)
	dock.title:SetPoint("LEFT")
	dock.title:SetPoint("RIGHT")
	dock.title:SetWordWrap(false)

	local button, why = MV:CreateMakerPressButton(dock)
	if not button then return nil, why end
	button:SetSize(51, 51)
	button:SetPoint("TOPLEFT", 10, -42)
	dock.icon = ActionSkillIcon(button, 134400, 43)
	dock.icon:SetPoint("CENTER", button)
	dock.button = button
	dock.next = Text(dock, 14, TEXT)
	dock.next:SetPoint("TOPLEFT", button, "TOPRIGHT", 8, -3)
	dock.next:SetPoint("RIGHT", -12, 0)
	dock.next:SetWordWrap(false)
	dock.state = Text(dock, 12, MUTED)
	dock.state:SetPoint("TOPLEFT", dock.next, "BOTTOMLEFT", 0, -5)
	dock.state:SetPoint("RIGHT", -12, 0)
	dock.state:SetMaxLines(2)

	local close = self:MakeButton(dock, "Close", 27, function()
		local ok, reason = MV:ArmMakerPressButton(button, {})
		if not ok then self:SetStatus(reason, true); return end
		self:ReleaseMakerPressBar()
		if self.makerPressBarPicker then self.makerPressBarPicker:Hide() end
		if dock.moving then dock.moving = nil; dock:StopMovingOrSizing() end
		dock:Hide()
		dock.plan, dock.maker = nil, nil
	end)
	close:SetPoint("TOPRIGHT", -7, -5)
	AttachTooltip(close, "Close sequence", { "Disarms the click sequence." })
	local reset = self:MakeButton(dock, "Reset", 66, function()
		if dock.stale or not dock.plan then return end
		local ok, reason = MV:ArmMakerPressButton(button, dock.plan)
		if not ok then self:SetStatus(reason, true); return end
		self:UpdateMakerPressDock()
	end)
	reset:SetPoint("BOTTOMRIGHT", -8, 8)
	reset:SetHeight(22)
	dock.reset = reset
	local bar = self:MakeButton(dock, "Bar & key", 102, function()
		self:MakerRun("choose action bar", self.OpenMakerPressBarPicker)
	end)
	bar:SetPoint("BOTTOMLEFT", 9, 8)
	bar:SetHeight(22)
	dock.bar = bar
	AttachTooltip(bar, "Action bar and key", { "Choose an empty native bar slot. You can also drag the action icon to a bar." })
	button:RegisterForDrag("LeftButton")
	button:SetScript("OnDragStart", function()
		if dock.stale or (InCombatLockdown and InCombatLockdown()) then return end
		self:BeginDrag({ makerPressDock = dock, icon = dock.icon:GetTexture() }, "client")
	end)
	button:SetScript("OnDragStop", function()
		if self.drag and self.drag.makerPressDock == dock then self:DropDrag() end
	end)
	button:SetScript("OnEnter", function()
		GameTooltip:SetOwner(button, "ANCHOR_TOP")
		GameTooltip:SetText(dock.next:GetText(), 1, 1, 1)
		local press = dock.plan and dock.plan[button:GetAttribute("mvp-next") or 1]
		if press and press.body then GameTooltip:AddLine(press.body, 0.72, 0.70, 0.80, true) end
		GameTooltip:AddLine(dock.state:GetText(), 0.72, 0.70, 0.80, true)
		GameTooltip:AddLine("Drag to an empty action-bar slot.", 0.72, 0.70, 0.80, true)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	button:HookScript("PostClick", function()
		self:UpdateMakerPressDock()
		if GameTooltip.IsOwned and GameTooltip:IsOwned(button) then button:GetScript("OnEnter")() end
	end)
	dock:RegisterEvent("PLAYER_REGEN_ENABLED")
	dock:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
	dock:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
	dock:SetScript("OnEvent", function(_, event)
		if not dock:IsShown() or not dock.plan then return end
		if event == "PLAYER_REGEN_ENABLED" then
			if dock.stale then
				MV:ArmMakerPressButton(button, {})
				self:ReleaseMakerPressBar()
			elseif dock.resetAfterCombat then button:SetAttribute("mvp-next", 1) end
		end
		self:UpdateMakerPressDock()
	end)
	self.makerPressDock = dock
	return dock
end

function UI:UpdateMakerPressDock()
	local dock = self.makerPressDock
	if not dock or not dock.plan then return end
	local count = dock.button:GetAttribute("mvp-count") or 0
	local index = dock.button:GetAttribute("mvp-next") or 1
	local press = count > 0 and dock.plan[index]
	Skin.SetIcon(dock.icon, press and press.icon or 134400)
	dock.next:SetText(press and press.label or "Sequence needs rearming")
	dock.state:SetText(dock.stale and (press and "Previous sequence armed until combat ends" or
		"Return to Maker to arm your changes.") or ("%d of %d · Click to advance"):format(index, count))
	showIf(dock.reset, not dock.stale)
	showIf(dock.bar, not dock.stale)
	dock.bar:SetLabel(dock.barTarget and "Bar linked" or "Bar & key")
	self:RefreshMakerPressBar(press and press.icon or 134400)
end

function UI:RefreshMakerPressBar(icon)
	local dock = self.makerPressDock
	local target = dock and dock.barTarget
	if not target then return end
	local button = target.button
	local current = MV:MakerNativeBarTarget(button)
	local empty = current and current.slot == target.slot and not GetActionInfo(target.slot)
		and button:GetAttribute("clickbutton") == dock.button
	Skin.SetIcon(target.icon, icon)
	showIf(target.icon, empty and not dock.stale)
end

function UI:ReleaseMakerPressBar()
	local dock = self.makerPressDock
	if not dock or not dock.barTarget then return true end
	local ok, why = MV:RemoveMakerPressFromBar(dock.barControl, dock.barTarget, dock.button)
	if not ok then self:SetStatus(why, true); return false end
	dock.barTarget.icon:Hide()
	dock.barTarget, dock.boundKey = nil, nil
	dock.bar:SetLabel("Bar & key")
	return true
end

function UI:PlaceMakerPressOnBar(target)
	local dock = self.makerPressDock
	if not dock or not dock.plan or dock.stale or not target then return false end
	if InCombatLockdown and InCombatLockdown() then
		self:SetStatus("Leave combat to place a sequence on an action bar.", true)
		return false
	end
	local old = dock.barTarget
	if old and old.button == target.button and old.slot == target.slot then return true end
	if not dock.barControl then
		dock.barControl = CreateFrame("Frame", nil, UIParent, "SecureHandlerBaseTemplate")
	end
	-- Connect the new slot first so a refused drop leaves the previous slot
	-- and key usable.
	local ok, reason = MV:PlaceMakerPressOnBar(dock.barControl, target, dock.button)
	if not ok then self:SetStatus(reason, true); return false, reason end
	if old and not self:ReleaseMakerPressBar() then
		MV:RemoveMakerPressFromBar(dock.barControl, target, dock.button)
		return false, "The previous slot could not be released."
	end
	dock.barIcons = dock.barIcons or {}
	local art = dock.barIcons[target.button]
	if not art then
		art = target.button:CreateTexture(nil, "OVERLAY")
		art:SetPoint("TOPLEFT", target.button, "TOPLEFT", 3, -3)
		art:SetPoint("BOTTOMRIGHT", target.button, "BOTTOMRIGHT", -3, 3)
		dock.barIcons[target.button] = art
	end
	target.icon = art
	dock.barTarget = target
	self:UpdateMakerPressDock()
	self:SetStatus("Placed the click sequence on " .. target.label .. ".", false, "success")
	return true
end

function UI:DropMakerPressOnBar(dock)
	if dock ~= self.makerPressDock then return end
	local focus
	if GetMouseFoci then
		local foci = GetMouseFoci()
		focus = foci and foci[1]
	end
	if not focus and GetMouseFocus then focus = GetMouseFocus() end
	while focus do
		local target = MV:MakerNativeBarTarget(focus)
		if target then self:PlaceMakerPressOnBar(target); return end
		focus = focus.GetParent and focus:GetParent()
	end
	self:SetStatus("Drop onto an empty native slot, or choose a slot in Bar & key.", true)
end

function UI:BuildMakerPressBarPicker()
	local frame = CreateFrame("Frame", "MacroVaultProPressBarPicker", UIParent)
	Skin.Floating(frame)
	frame:SetSize(376, 324)
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:SetPoint("CENTER", UIParent, "CENTER", 0, 15)
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:Hide()
	StylePane(frame, "sidebar")
	Section(frame, "Action bar and key")
	local close = self:MakeButton(frame, "Close", 28, function() frame:Hide() end)
	close:SetPoint("TOPRIGHT", -10, -7)
	AttachTooltip(close, "Close action bar picker", {})
	local host = CreateFrame("Frame", nil, frame)
	host:SetPoint("TOPLEFT", 12, -50)
	host:SetPoint("BOTTOMRIGHT", -12, 96)
	frame.slots = self:CreateList(host, 31)
	frame.slots:SetEmptyText("No visible empty slots on the numbered bars. Drag the dock icon to a visible native slot.")
	frame.notice = Text(frame, 12, MUTED)
	frame.notice:SetPoint("BOTTOMLEFT", 12, 51)
	frame.notice:SetPoint("RIGHT", -12, 0)
	frame.notice:SetMaxLines(3)
	frame.bind = self:MakeButton(frame, "Set key", 103, function()
		if InCombatLockdown and InCombatLockdown() then
			frame.notice:SetText("Leave combat to assign a key.")
			return
		end
		frame.listening = self.makerPressDock.barTarget
		frame.notice:SetText("Press an unused key or chord. Escape cancels.")
		frame:EnableKeyboard(true)
		frame:SetPropagateKeyboardInput(false)
	end)
	frame.bind:SetPoint("BOTTOMLEFT", 12, 11)
	frame.clear = self:MakeButton(frame, "Clear key", 103, function()
		local dock = self.makerPressDock
		local ok, why = MV:ClearMakerPressBarKey(dock.barControl)
		if not ok then frame.notice:SetText(why); return end
		dock.boundKey = nil
		self:RefreshMakerPressBarPicker()
	end)
	frame.clear:SetPoint("LEFT", frame.bind, "RIGHT", 6, 0)
	frame.remove = self:MakeButton(frame, "Release slot", 117, function()
		if self:ReleaseMakerPressBar() then self:RefreshMakerPressBarPicker() end
	end)
	frame.remove:SetPoint("BOTTOMRIGHT", -12, 11)
	local function stopListening()
		frame.listening = nil
		frame:EnableKeyboard(false)
	end
	frame:SetScript("OnHide", stopListening)
	frame:SetScript("OnKeyDown", function(_, key)
		if not frame.listening then return end
		if key == "LSHIFT" or key == "RSHIFT" or key == "LCTRL" or key == "RCTRL"
			or key == "LALT" or key == "RALT" or key == "UNKNOWN" then return end
		local target = frame.listening
		stopListening()
		if key == "ESCAPE" then self:RefreshMakerPressBarPicker(); return end
		local dock = self.makerPressDock
		if target ~= dock.barTarget then self:RefreshMakerPressBarPicker(); return end
		local chord = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "")
			.. (IsShiftKeyDown() and "SHIFT-" or "") .. key
		local ok, why = MV:BindMakerPressBarKey(dock.barControl, dock.barTarget, chord)
		if not ok then frame.notice:SetText(why); return end
		dock.boundKey = dock.barControl.makerKey
		self:RefreshMakerPressBarPicker()
		frame.notice:SetText(chord .. " now activates " .. dock.barTarget.label .. ".")
	end)
	self.makerPressBarPicker = frame
	tinsert(UISpecialFrames, "MacroVaultProPressBarPicker")
	return frame
end

function UI:RefreshMakerPressBarPicker()
	local frame, dock = self.makerPressBarPicker, self.makerPressDock
	if frame.listening then
		frame.listening = nil
		frame:EnableKeyboard(false)
	end
	local target = dock and dock.barTarget
	frame.slots:SetItems(MV:ListMakerNativeBarTargets(), function(row, item)
		row.name:SetText(item.label)
		Skin.SetIcon(row.icon, dock.icon:GetTexture())
		local key = GetBindingKey and GetBindingKey(item.command)
		row.tag:SetText(key and ("Empty · " .. key) or "Empty slot")
	end, function(item)
		local ok, why = self:PlaceMakerPressOnBar(item)
		if ok then self:RefreshMakerPressBarPicker()
		else frame.notice:SetText(why or "The action bar could not be changed.") end
	end)
	frame.slots:SetSelected(target and target.name)
	frame.bind:SetEnabled(target ~= nil)
	frame.clear:SetEnabled(dock.boundKey ~= nil)
	frame.remove:SetEnabled(target ~= nil)
	if target then
		local key = dock.boundKey or (target.command and GetBindingKey and GetBindingKey(target.command))
		frame.notice:SetText(target.label .. (key and (" · " .. key) or " · Ready"))
	else
		frame.notice:SetText("Click an empty slot or drag the dock icon onto a native bar.")
	end
end

function UI:OpenMakerPressBarPicker()
	local dock = self.makerPressDock
	if not dock or dock.stale or not dock.plan then return end
	local frame = self.makerPressBarPicker or self:BuildMakerPressBarPicker()
	frame.slots:ResetScroll()
	self:RefreshMakerPressBarPicker()
	frame:Show()
	frame:Raise()
end

function UI:CheckMakerPressDraft(maker, preview)
	local dock = self.makerPressDock
	if not dock or not dock.plan or not dock:IsShown() or dock.stale then return end
	if dock.maker == maker and dock.recipe == MV:ExportMakerString(maker)
		and dock.preview == preview then return end
	dock.stale = true
	if MV:ArmMakerPressButton(dock.button, {}) then self:ReleaseMakerPressBar() end
	if self.makerPressBarPicker then self.makerPressBarPicker:Hide() end
	self:UpdateMakerPressDock()
end

function UI:ArmMakerPresses()
	local maker = MV:GetMaker()
	if maker.mode ~= "native" then return end
	if InCombatLockdown and InCombatLockdown() then
		self:SetStatus("Leave combat to arm the click sequence.", true)
		return
	end
	local plan, problems = MV:CompileMakerPresses(maker)
	if #plan == 0 then self:SetStatus(problems[1] or "Add a step before arming the sequence.", true); return end
	local dock, why = self.makerPressDock
	if not dock then dock, why = self:BuildMakerPressDock() end
	if not dock then self:SetStatus(why, true); return end
	local armed, reason = MV:ArmMakerPressButton(dock.button, plan)
	if not armed then self:SetStatus(reason, true); return end
	dock.maker, dock.plan, dock.stale = maker, plan, nil
	dock.resetAfterCombat = maker.resets.combat == true
	dock.recipe, dock.preview = MV:ExportMakerString(maker), MV:PreviewMakerPresses(maker)
	dock.title:SetText(maker.name ~= "" and maker.name or "Click sequence")
	self:UpdateMakerPressDock()
	dock:Show()
	dock:Raise()
	self:SetStatus("Sequence armed. Click the icon to play the next action. Drag its title to move it.", false, "success")
end

function UI:CommitMakerResetSeconds()
	local box = self.makerResetSecondsBox
	if not box then return end

	local ok, why = MV:SetMakerResetSeconds(tonumber(box:GetText() or ""))
	if not ok then
		self:RefreshMaker()
		self:SetStatus((why or "That is not a number of seconds") .. " - kept the previous value.", true)
		return
	end

	self:RefreshMaker()
	self:SetStatus(("The seconds field is %d - it applies while its toggle is switched on."):format(
		MV:GetMaker().resetSeconds))
end

function UI:RefreshMakerConditions()
	local popup = self.makerCondPopup
	for index, row in ipairs(self.makerRows or {}) do
		local selected = (popup and popup:IsShown() and index == self.makerCondStep)
			or index == self.makerOptionTarget or index == self.makerReviewStep
		SetBorderColor(row.node, unpack(selected and C.accentLine or C.border))
		SetBorderColor(row.plate, unpack(selected and C.accentLine or C.border))
		showIf(row.selection, selected)
		showIf(row.selectionEdge, selected)
		row.cond:SetActive(selected or row.hasConditions)
		row.branch:SetAlpha(selected and 1 or 0.75)
		row.node.iconRing:SetBorderColor(unpack(selected and C.accent or Skin.actionBorder))
	end
	if not popup or not popup:IsShown() then
		showIf(self.makerInspectorHint, not self.makerInsertPosition)
		return
	end

	local index = self.makerCondStep
	local step = index and MV:GetMaker().steps[index]
	if not step then
		popup:Hide()
		self.makerInspectorHint:Show()
		self.makerCondStep = nil
		return
	end

	if self.makerCondHeader then
		local row = self.makerRows[index]
		self.makerCondHeader:SetText(row and row.stepName or step.value)
		self.makerCondIcon:SetTexture(row and row.stepIcon or 134400)
	end
	for token, button in pairs(self.makerTargetButtons or {}) do
		button:SetActive((step.target or "target") == token)
		button:SetAlpha(step.kind ~= "macro" and 1 or 0.4)
	end
	for token, button in pairs(self.makerCondButtons or {}) do
		local on = MV:MakerStepHasCondition(step, token)
		button:SetActive(on)
		showIf(button.checkmark, on)
		-- Toggles that would contradict what is already on the step are dimmed: the
		-- combination never fires, so offering it evenly would invite a dead step.
		local blocked = not on and MV:MakerConditionConflicts(step.conditions, token)
		button:SetAlpha(step.kind ~= "macro" and (blocked and 0.4 or 1) or 0.4)
	end
end

function UI:OpenMakerConditions(index, anchor)
	local popup = self.makerCondPopup
	if not popup or not index or not anchor then return end
	if self.makerInsertPosition then
		self.makerInsertPosition = nil
		self:RefreshMaker()
	end

	self.makerCondStep = index
	self.makerReviewStep = nil
	popup:Show()
	self.makerInspectorHint:Hide()
	self:RefreshMakerConditions()
	self:RefreshMakerPreview(MV:GetMaker())
end

function UI:ToggleMakerConditions(index)
	local popup = self.makerCondPopup
	if not popup or not index then return end

	if popup:IsShown() and self.makerCondStep == index then
		popup:Hide()
		self.makerInspectorHint:Show()
		self.makerCondStep = nil
		self:RefreshMakerConditions()
		self:RefreshMakerPreview(MV:GetMaker())
		return
	end

	local row = self.makerRows and self.makerRows[index]
	self:OpenMakerConditions(index, row or self.frame)
end

function UI:SetMakerTarget(token)
	local index = self.makerCondStep
	if not index then return end

	local step = MV:GetMaker().steps[index]
	if token == "clear" and step and not step.target then return end
	local wanted = (step and step.target == token) and "clear" or token

	local ok, why = MV:SetMakerStepTarget(index, wanted)
	if not ok then
		self:SetStatus(why or "Could not set that target.", true)
		return
	end

	self:RefreshMaker()
	local bracket = MV:MakerConditionClause(MV:GetMaker().steps[index])
	self:SetStatus(bracket
		and ("Step %d now casts on %s."):format(index, bracket)
		or ("Step %d casts on your current target again."):format(index))
	self:RefreshMakerConditions()
end

function UI:ApplyMakerOption(position, option)
	local step = MV:GetMaker().steps[position]
	if not MV:MakerStepHasTargeting(step) then return end
	self:OpenMakerConditions(position, self.makerRows[position])
	if option.target and step.target ~= option.target then
		self:SetMakerTarget(option.target)
	elseif option.condition and not MV:MakerStepHasCondition(step, option.condition) then
		self:ToggleMakerCondition(option.condition)
	else
		self:SetStatus("That spell already has this option.")
	end
end

function UI:ToggleMakerCondition(token)
	local index = self.makerCondStep
	if not index then return end

	local ok, why = MV:ToggleMakerStepCondition(index, token)
	if not ok then
		self:SetStatus(why or "Could not change that condition.", true, "blocked")
		return
	end

	self:RefreshMaker()
	local bracket = MV:MakerConditionClause(MV:GetMaker().steps[index])
	self:SetStatus(bracket
		and ("Step %d now runs on %s."):format(index, bracket)
		or ("Step %d has no target or conditions - it runs every time, on your target."):format(index))
	self:RefreshMakerConditions()
end

function UI:ToggleMakerResetChoice(key)
	local ok, why = MV:ToggleMakerReset(key)
	if not ok then
		self:SetStatus(why or "Could not change that reset.", true)
		return
	end

	local maker = MV:GetMaker()
	self:RefreshMaker()

	local short = MV:SequenceResetShort(maker)
	local applies = maker.mode == "sequence" and "" or " It applies once Runs says sequence."
	if short == "none" then
		self:SetStatus("No reset - the sequence only starts over when it runs out of spells." .. applies)
		return
	end
	self:SetStatus(("Reset: %s - Build macro writes reset=%s.%s"):format(short, short, applies))
end

function UI:ToggleMakerScope()
	local maker = MV:GetMaker()
	maker.scope = maker.scope == "char" and "account" or "char"
	MV:SaveMaker()
	self:RefreshMaker()
	self:SetStatus(maker.scope == "char"
		and "The built macro goes to this character."
		or "The built macro is account-wide.")
end

function UI:RefreshMakerAction(maker, body, problems)
	if not self.makerPrimary then return end
	local current = MV:FindMakerOutput(maker)
	local saved = current ~= nil
	showIf(self.makerViewOutput, saved)
	self.makerReadiness:ClearAllPoints()
	self.makerReadiness:SetPoint("LEFT", self.makerBlockUndo, "RIGHT", 14, 0)
	self.makerReadiness:SetPoint("RIGHT", saved and self.makerViewOutput or self.makerShareButton, "LEFT", -14, 0)
	local issue = problems[1]
	local sizeIssue = maker.mode ~= "press" and maker.mode ~= "native" and #body > MV.MAX_BODY
	self:CheckMakerPressDraft(maker, body)
	local label, hint, color
	self.makerIssueStep = nil
	if issue then
		self.makerIssueStep = tonumber(issue:match("^step (%d+):"))
		label = self.makerIssueStep and ("Review step %d"):format(self.makerIssueStep) or "Review macro"
	elseif sizeIssue then
		issue = ("Uses %d of %d allowed characters. Remove a step or shorten one of its macros."):format(#body, MV.MAX_BODY)
		label = "Review macro size"
	end
	self.makerIssue = issue
	if issue then
		self.makerAction = "review"
		hint, color = issue:gsub("^step (%d+):", "Step %1."), CORAL
	elseif #maker.steps == 0 then
		self.makerAction, label = "insert", "Add first step"
		hint, color = "Add a spell, saved macro, or block to start the tree.", MUTED
	elseif maker.mode == "press" then
		self.makerAction, label = "gse", "Export to GSE"
		hint, color = "One block per press. Copy the share and import it in GSE to run it.", MINT
	elseif maker.mode == "native" then
		self.makerAction, label = "native", "Arm sequence"
		hint, color = "Arm the movable icon, then click once for each action.", MINT
	elseif saved and not self:MakerPickupProblem(maker, body, problems, current) then
		self.makerAction, label = "pickup", "Pick up"
		hint, color = "Built and ready. Open Pick up to drag this macro to your bar.", MINT
	else
		local rebuild = saved and current.scope == maker.scope
		self.makerAction, label = "build", rebuild and "Rebuild macro" or "Build macro"
		hint = rebuild and ("The draft changed. Rebuild to update slot %d."):format(current.index)
			or "Build to save this draft as a WoW macro."
		color = rebuild and ACCENT or MUTED
	end
	self.makerPrimary:SetLabel(label)
	self.makerReadiness:SetText(hint)
	self.makerReadiness:SetTextColor(color[1], color[2], color[3])
	if self.makerPickupGrid and self.makerPickupGrid:IsShown() then
		if self.makerAction == "pickup" then
			self:RefreshMakerPickupGrid(current)
		else
			self.makerPickupGrid:Hide()
		end
	end
	if GameTooltip.IsOwned and GameTooltip:IsOwned(self.makerPrimary) then
		self.makerPrimary:GetScript("OnEnter")(self.makerPrimary)
	end
end

function UI:ReviewMakerProblem()
	local position = self.makerIssueStep
	if position then
		self:RevealMakerNode(position)
		local maker = MV:GetMaker()
		local step = maker.steps[position]
		if MV:MakerStepHasTargeting(step) then
			self:OpenMakerConditions(position, self.makerRows[position])
		else
			self.makerCondStep = nil
			self.makerCondPopup:Hide()
			self.makerReviewStep = position
			self:RefreshMakerConditions()
			self:RefreshMakerPreview(maker)
		end
	end
	self:SetStatus(self.makerIssue or "Review the macro preview.", true, "blocked")
end

function UI:BuildMaker()
	local index, err = MV:BuildMakerMacro()
	if not index then
		-- An empty sequence is a normal stage, not a failure.
		self:SetStatus(err or "Could not build the macro.", true, "blocked")
		return
	end

	local macro = MV:GetMacro(index)
	self.selectedMacroIndex = index
	self:RefreshMaker()
	self:RefreshMacros()
	self:SetStatus(("Built '%s' in slot %d - %d characters. Open Pick up to drag its icon to your bar."):format(
		macro and macro.name or "macro", index, #((macro and macro.body) or "")), false, "success")
end

function UI:MakerPickupProblem(maker, body, problems, built)
	if not (built or MV:FindMakerOutput(maker)) then
		return "Build the sequence before picking it up."
	end
	local icon = maker.icon or (maker.steps[1] and maker.steps[1].icon) or 134400
	if maker.builtRecipe ~= MV:ExportMakerString(maker) or maker.builtScope ~= maker.scope
		or maker.builtDraftIcon ~= icon or #problems > 0 or body ~= maker.builtBody then
		return "The sequence changed. Build it again before picking it up."
	end
end

local PICKUP_COLUMNS, PICKUP_ROWS, PICKUP_TILE, PICKUP_GAP = 6, 3, 46, 8
local PICKUP_GRID_TOP, PICKUP_MIN_HEIGHT = 104, 205
local PICKUP_HINT = "Drag a macro icon to your action bar."
local GAMEPAD_PICKUP_HINT = "Drag an icon to an empty Gamepad slot."

function UI:BuildMakerPickupGrid()
	local frame = CreateFrame("Frame", "MacroVaultProPickupGrid", self.frame)
	Skin.Floating(frame)
	frame:SetSize(344, 282)
	-- Maker's window is already DIALOG, with nested inspector frames above its base level.
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:EnableMouseWheel(true)
	frame:Hide()
	StylePane(frame, "sidebar")
	tinsert(UISpecialFrames, "MacroVaultProPickupGrid")
	Section(frame, "Action bar pickup")

	local close = self:MakeButton(frame, "Close", 24, function() frame:Hide() end)
	close:SetPoint("TOPRIGHT", -10, -8)
	AttachTooltip(close, "Close", {}, "ANCHOR_LEFT")

	frame.hint = Text(frame, 14, MUTED)
	frame.hint:SetPoint("TOPLEFT", 14, -45)
	frame.hint:SetPoint("RIGHT", -14, 0)

	local search = self:MakeEditBox(frame, 316, 24)
	search:SetPoint("TOPLEFT", 14, -68)
	search:SetTextInsets(8, 30, 0, 0)
	search:SetScript("OnEnterPressed", function(box) box:ClearFocus() end)
	search:SetScript("OnEscapePressed", function(box)
		box:SetText("")
		box:ClearFocus()
	end)
	search:SetScript("OnTextChanged", function()
		if frame:IsShown() then self:MakerRun("filter pickup grid", self.FilterMakerPickupGrid, 1) end
	end)
	frame.search = search
	frame.placeholder = Text(search, 14, MUTED)
	frame.placeholder:SetPoint("LEFT", 8, 0)
	frame.placeholder:SetText("Find a saved macro")
	frame.clearSearch = self:MakeButton(search, "x", 22, function()
		search:SetText("")
		search:SetFocus()
	end)
	frame.clearSearch:SetPoint("RIGHT", -1, 0)
	AttachTooltip(frame.clearSearch, "Clear macro search", {}, "ANCHOR_LEFT")

	frame.empty = Text(frame, 14, MUTED, "CENTER")
	frame.empty:SetPoint("TOP", 0, -119)
	frame.empty:SetText("No saved macros match.")

	local function pageByWheel(_, delta)
		if delta == 0 or self:CursorHoldsSomething() then return end
		self:MakerRun("page pickup grid", self.SetMakerPickupPage, frame.page + (delta < 0 and 1 or -1))
	end
	frame:SetScript("OnMouseWheel", pageByWheel)
	frame.slots = {}
	for position = 1, PICKUP_COLUMNS * PICKUP_ROWS do
		local slot = SkillNode(frame, PICKUP_TILE, 134400)
		local column = (position - 1) % PICKUP_COLUMNS
		local row = math.floor((position - 1) / PICKUP_COLUMNS)
		slot:SetPoint("TOPLEFT", 14 + column * (PICKUP_TILE + PICKUP_GAP), -PICKUP_GRID_TOP - row * (PICKUP_TILE + PICKUP_GAP))
		slot:RegisterForClicks("LeftButtonUp")
		slot:RegisterForDrag("LeftButton")
		slot:EnableMouseWheel(true)
		slot:SetScript("OnMouseWheel", pageByWheel)
		slot:SetScript("OnMouseDown", function(button, mouseButton)
			if mouseButton == "LeftButton" then
				search:ClearFocus()
				button.pressedMacro = button.macro
			end
		end)
		slot:SetScript("OnClick", function(button)
			local macro = button.pressedMacro or button.macro
			button.pressedMacro = nil
			if macro and sameMacro(macro, button.macro) then
				self:SelectMakerPickupMacro(button.macro)
				self:Feedback("select")
			end
		end)
		slot:SetScript("OnDragStart", function(button)
			local macro = button.pressedMacro or button.macro
			button.pressedMacro = nil
			if frame:IsShown() and macro then
				frame.hint:SetText(frame.returnToMaker and GAMEPAD_PICKUP_HINT or PICKUP_HINT)
				self:MakerRun("start pickup drag", function(ui)
					button.dragMacro = ui:DragMakerPickupMacro(macro)
				end)
			end
		end)
		slot:SetScript("OnDragStop", function(button)
			local macro = button.dragMacro
			button.dragMacro = nil
			if macro then
				local function finish()
					frame.returnToMaker = nil
					self:MakerRun("finish pickup drag", self.FinishMacroPickup, macro)
					frame:Hide()
				end
				-- The bar receives the release before Maker closes its drag source.
				if C_Timer and C_Timer.After then C_Timer.After(0, finish) else finish() end
			end
		end)
		slot:SetScript("OnEnter", function(button)
			local macro = button.macro
			if not macro then return end
			GameTooltip:SetOwner(button, "ANCHOR_LEFT")
			GameTooltip:SetText(macro.name, 1, 1, 1)
			local scope = macro.scope == "char" and "Character" or "Account"
			GameTooltip:AddLine(("%s macro · WoW slot %d"):format(scope, macro.index), 0.82, 0.82, 0.88)
			GameTooltip:AddLine("Click to select. Drag to an action bar.", 0.72, 0.70, 0.80)
			GameTooltip:Show()
		end)
		slot:SetScript("OnLeave", function() GameTooltip:Hide() end)
		frame.slots[position] = slot
	end

	frame.selectionLabel = Text(frame, 14, TEXT)
	frame.selectionLabel:SetPoint("BOTTOMLEFT", 14, 18)
	frame.selectionLabel:SetPoint("RIGHT", -131, 0)
	frame.selectionLabel:SetWordWrap(false)
	frame.previous = self:MakeButton(frame, "Previous", 24, function() self:SetMakerPickupPage(frame.page - 1) end)
	frame.previous:SetPoint("BOTTOMRIGHT", -90, 12)
	AttachTooltip(frame.previous, "Previous page", {}, "ANCHOR_LEFT")
	frame.next = self:MakeButton(frame, "Next", 24, function() self:SetMakerPickupPage(frame.page + 1) end)
	frame.next:SetPoint("BOTTOMRIGHT", -14, 12)
	AttachTooltip(frame.next, "Next page", {}, "ANCHOR_LEFT")
	frame.pageLabel = Text(frame, 13, MUTED, "CENTER")
	frame.pageLabel:SetPoint("LEFT", frame.previous, "RIGHT", 1, 0)
	frame.pageLabel:SetPoint("RIGHT", frame.next, "LEFT", -1, 0)
	frame:SetScript("OnHide", function()
		search:ClearFocus()
		for _, slot in ipairs(frame.slots) do
			slot.pressedMacro, slot.dragMacro = nil, nil
		end
		GameTooltip:Hide()
		if frame.returnToMaker then
			frame.returnToMaker = nil
			self.frame:Show()
		end
	end)
	self.makerPickupGrid = frame
	return frame
end

function UI:SelectMakerPickupMacro(macro)
	local frame = self.makerPickupGrid
	frame.selected = macro
	frame.selectionLabel:SetText(macro and macro.name or "")
	for _, slot in ipairs(frame.slots) do
		local selected = macro and slot.macro == macro
		SetBorderColor(slot, unpack(selected and C.accentLine or C.border))
		slot.iconRing:SetBorderColor(unpack(selected and C.accent or Skin.actionBorder))
	end
end

function UI:SetMakerPickupPage(page)
	local frame = self.makerPickupGrid
	local count = #frame.slots
	local pages = math.max(1, math.ceil(#frame.macros / count))
	frame.page = math.max(1, math.min(page, pages))
	local offset = (frame.page - 1) * count
	local rows = math.max(1, math.ceil(math.min(count, #frame.macros - offset) / PICKUP_COLUMNS))
	frame:SetHeight(PICKUP_MIN_HEIGHT + (rows - 1) * (PICKUP_TILE + PICKUP_GAP))
	showIf(frame.empty, #frame.macros == 0)
	frame.pageLabel:SetText(("%d / %d"):format(frame.page, pages))
	showIf(frame.pageLabel, pages > 1)
	showIf(frame.previous, pages > 1)
	showIf(frame.next, pages > 1)
	frame.previous:SetEnabled(frame.page > 1)
	frame.next:SetEnabled(frame.page < pages)
	frame.previous:SetAlpha(frame.page > 1 and 1 or 0.45)
	frame.next:SetAlpha(frame.page < pages and 1 or 0.45)

	local selected
	for position, slot in ipairs(frame.slots) do
		local macro = frame.macros[offset + position]
		slot.macro = macro
		showIf(slot, macro ~= nil)
		if macro then
			Skin.SetIcon(slot.icon, macro.icon or 134400)
			if sameMacro(frame.selected, macro) and frame.selected.index == macro.index then
				selected = macro
			end
		end
	end
	self:SelectMakerPickupMacro(selected or frame.slots[1].macro)
end

function UI:FilterMakerPickupGrid(page)
	local frame = self.makerPickupGrid
	local rawSearch = frame.search:GetText() or ""
	local term = MV.trim(rawSearch):lower()
	showIf(frame.placeholder, rawSearch == "")
	showIf(frame.clearSearch, rawSearch ~= "")
	GameTooltip:Hide()
	local matchesByName = {}
	for _, macro in ipairs(frame.allMacros) do
		if matches(macro.name, term) then matchesByName[#matchesByName + 1] = macro end
	end
	frame.macros = matchesByName
	self:SetMakerPickupPage(page)
end

function UI:RefreshMakerPickupGrid(built)
	local frame = self.makerPickupGrid
	local macros = { built }
	for _, macro in ipairs(MV:GetMacros()) do
		if macro.index ~= built.index then macros[#macros + 1] = macro end
	end
	frame.allMacros = macros
	self:FilterMakerPickupGrid(frame.page or 1)
end

function UI:OpenMakerPickupGrid()
	local maker = MV:GetMaker()
	local body, problems = MV:ComposeMaker(maker)
	local built = MV:FindMakerOutput(maker)
	local problem = self:MakerPickupProblem(maker, body, problems, built)
	if problem then
		self:RefreshMaker()
		self:SetStatus(problem, true, "blocked")
		return
	end
	local frame = self.makerPickupGrid or self:BuildMakerPickupGrid()
	if frame:IsShown() then
		frame:Hide()
		return
	end
	if self.makerShare then self.makerShare:Hide() end
	if self.makerBlockDialog then self.makerBlockDialog:Hide() end
	if self.makerDraftDialog then self.makerDraftDialog:Hide() end
	frame.page, frame.selected = 1, nil
	frame.search:SetText("")
	self:RefreshMakerPickupGrid(built)
	GameTooltip:Hide()
	frame:ClearAllPoints()
	if gamepadBarVisible() then
		-- The main window overlaps the Gamepad bar. Keep only the drag source open.
		frame:SetParent(UIParent)
		frame:SetScale(self.frame:GetScale())
		frame:SetPoint("TOP", UIParent, "TOP", 226, -160)
		frame.returnToMaker = true
		self.frame:Hide()
	else
		frame:SetParent(self.frame)
		frame:SetScale(1)
		frame:SetPoint("BOTTOMRIGHT", self.makerPrimary, "TOPRIGHT", 0, 8)
	end
	frame.hint:SetText(frame.returnToMaker and GAMEPAD_PICKUP_HINT or PICKUP_HINT)
	frame:Show()
end

function UI:DragMakerPickupMacro(macro)
	if self:CursorHoldsSomething() then
		local message = "Place or clear what is on your cursor first."
		self.makerPickupGrid.hint:SetText(message)
		self:SetStatus(message, true, "blocked")
		return
	end
	local maker = MV:GetMaker()
	local body, problems = MV:ComposeMaker(maker)
	local problem = self:MakerPickupProblem(maker, body, problems)
	if problem then
		self:RefreshMaker()
		self:SetStatus(problem, true, "blocked")
		return
	end

	local current = MV:GetMacro(macro.index)
	if not sameMacro(macro, current) then
		self:RefreshMaker()
		local message = "Macro changed. Drag its current icon."
		self.makerPickupGrid.hint:SetText(message)
		self:SetStatus(message, true, "blocked")
		return
	end
	local ok, pickupError = MV:Pickup(current.index)
	if not ok then
		local message = pickupError or "Could not pick up that macro."
		self.makerPickupGrid.hint:SetText(message)
		self:SetStatus(message, true, "blocked")
		return
	end

	GameTooltip:Hide()
	return current
end

function UI:ClearMaker()
	local maker = MV:GetMaker()
	if self.makerClearedSteps and #maker.steps == 0 then
		maker.steps = self.makerClearedSteps
		self.makerClearedSteps = nil
		MV:SaveMaker()
		self:RefreshMaker()
		self:SetStatus("Restored the cleared steps.")
		return
	end
	if #maker.steps == 0 then return end
	self.makerClearedSteps = maker.steps
	MV:ClearMakerSteps()
	self:RefreshMaker()
	self:SetStatus("Sequence cleared. Use Undo clear to restore the steps.")
end

function UI:BuildMakerBlockDialog()
	if self.makerBlockDialog then return self.makerBlockDialog end

	local frame = CreateFrame("Frame", "MacroVaultProBlockFrame", UIParent)
	Skin.Floating(frame)
	frame:SetSize(432, 234)
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:SetPoint("CENTER", self.frame or UIParent, "CENTER", 0, 0)
	frame:Hide()
	StylePane(frame)
	tinsert(UISpecialFrames, "MacroVaultProBlockFrame")

	frame.title = Section(frame, "Save block")
	frame.hint = Text(frame, 14, MUTED)
	frame.hint:SetPoint("TOPLEFT", 14, -46)
	frame.hint:SetWidth(404)

	local fields = CreateFrame("Frame", nil, frame)
	fields:SetPoint("TOPLEFT", 14, -102)
	fields:SetSize(404, 57)
	frame.fields = fields
	local function field(label, x, width)
		local caption = Text(fields, 13, TEXT)
		caption:SetPoint("TOPLEFT", x, 0)
		caption:SetText(label)
		local box = self:MakeEditBox(fields, width, 30)
		box:SetPoint("TOPLEFT", x, -22)
		return box
	end
	frame.nameBox = field("Block name", 0, 214)
	frame.nameBox:SetMaxBytes(MV.MAKER_BLOCK_NAME_MAX)
	frame.firstBox = field("From step", 226, 82)
	frame.lastBox = field("To step", 322, 82)
	for _, box in ipairs({ frame.firstBox, frame.lastBox }) do
		box:SetNumeric(true)
		box:SetMaxLetters(2)
	end
	frame:SetScript("OnHide", function()
		frame.nameBox:ClearFocus()
		frame.firstBox:ClearFocus()
		frame.lastBox:ClearFocus()
	end)

	frame.problem = Text(frame, 13, CORAL)
	frame.problem:SetPoint("TOPLEFT", 14, -163)
	frame.problem:SetWidth(404)

	local cancel = self:MakeButton(frame, "Cancel", 98, function() frame:Hide() end)
	cancel:SetPoint("BOTTOMLEFT", 12, 8)
	frame.submit = self:MakeButton(frame, "Save block", 142, function()
		self:MakerRun("save or remove block", self.CommitMakerBlockDialog)
	end)
	frame.submit:SetPoint("BOTTOMRIGHT", -12, 8)
	Primary(frame.submit)
	for _, box in ipairs({ frame.nameBox, frame.firstBox, frame.lastBox }) do
		box:SetScript("OnEnterPressed", function()
			self:MakerRun("save block", self.CommitMakerBlockDialog)
		end)
	end
	self.makerBlockDialog = frame
	return frame
end

function UI:OpenMakerBlockDialog(block)
	local count = #MV:GetMaker().steps
	if not block and count == 0 then
		self:SetStatus("Add at least one step before saving a block.", true, "blocked")
		return
	end

	local frame = self:BuildMakerBlockDialog()
	if self.makerPickupGrid then self.makerPickupGrid:Hide() end
	frame.removing = block
	frame.title:SetText(block and "Remove block?" or "Save block")
	frame.hint:SetText(block and ('Remove "%s" from Saved blocks? Steps already in the tree are kept.'):format(block.name)
		or "Save consecutive steps as a block. Click its icon to append or drag it into the tree.")
	frame.submit:SetLabel(block and "Remove block" or "Save block")
	frame.problem:SetText("")
	showIf(frame.fields, not block)
	if not block then
		frame.nameBox:SetText("")
		frame.firstBox:SetText("1")
		frame.lastBox:SetText(tostring(count))
	end
	frame:Show()
	frame:Raise()
	if not block then frame.nameBox:SetFocus() end
end

function UI:CommitMakerBlockDialog()
	local frame = self.makerBlockDialog
	if not frame or not frame:IsShown() then return end
	local removing = frame.removing
	if removing then
		if not MV:RemoveMakerBlock(removing.key) then
			frame.problem:SetText("That block is no longer available.")
			return
		end
		frame:Hide()
		self:RefreshMaker()
		self:SetStatus(('Removed "%s" from Saved blocks.'):format(removing.name), false, "success")
	else
		local block, why = MV:SaveMakerBlock(frame.nameBox:GetText(),
			tonumber(frame.firstBox:GetText()), tonumber(frame.lastBox:GetText()))
		if not block then
			frame.problem:SetText(why)
			return
		end
		frame:Hide()
		self.makerSource = "blocks"
		if self.search and self:SearchTerm() ~= "" then self.search:SetText("") end
		self.makerList:ResetScroll()
		self:RefreshMaker()
		self:SetStatus(('Saved "%s". Drag its icon into the tree.'):format(block.name), false, "success")
	end
end

function UI:SelectGSEVersion(item)
	local exchange = self.gseExchange
	exchange.selected = item
	exchange.versions:SetSelected(item and item.key)
	local steps, reason, options = MV:PreviewGSEVersion(item)
	exchange.open:SetEnabled(steps ~= nil)
	exchange.native:SetEnabled(steps ~= nil)
	if not steps then
		exchange.importStatus:SetText(reason)
		exchange.setPreview(ColorMacroCommands(MV:DescribeGSEVersion(item)))
		return
	end
	local preview = {}
	for index, step in ipairs(steps) do
		local lines, why = MV:MakerStepLines(step)
		if step.kind == "pause" then lines = { "# " .. MV:MakerStepLabel(step) } end
		preview[#preview + 1] = ("# Press %d\n%s"):format(index, lines and table.concat(lines, "\n") or "# " .. why)
	end
	exchange.importStatus:SetText(("%s · Version %d · %d steps\n%s · %d copies%s"):format(
		item.name, item.version, #steps, options.order == "ReversePriority" and "Reverse priority" or options.order,
		options.copies, options.pause > 0 and (" · Pause %d presses"):format(options.pause) or ""))
	exchange.setPreview(ColorMacroCommands(table.concat(preview, "\n\n")))
end

function UI:ReadGSEExchange()
	local exchange = self.gseExchange
	local items, reason = MV:ReadGSEShare(exchange.incoming:GetText())
	exchange.versions:SetItems(items or {}, function(row, item)
		row.icon:SetTexture(glyph("layers"))
		row.name:SetText(item.name)
		row.tag:SetText(("Version %d%s"):format(item.version, item.active and " · Default" or ""))
	end, function(item) self:SelectGSEVersion(item) end)
	self:SelectGSEVersion(items and items[1])
	if not items then exchange.importStatus:SetText(reason) end
end

function UI:GenerateGSEShare()
	local exchange = self.gseExchange
	local maker = MV:GetMaker()
	local text, detail, options = MV:ExportMakerForGSE(maker, exchange.order, exchange.repeatBox:GetText(), exchange.pauseBox:GetText())
	exchange.outgoing:SetText(text or "")
	if not text then
		exchange.exportStatus:SetText(detail)
		return
	end
	maker.gse = options
	MV:SaveMaker()
	exchange.exportStatus:SetText(("Ready to copy · %s\nPress Ctrl+C, import in GSE, then assign your key or action bar."):format(detail))
	exchange.outgoing:SetFocus()
	exchange.outgoing:HighlightText()
end

function UI:BuildGSEExchange()
	local exchange = CreateFrame("Frame", "MacroVaultProGSEExchange", self.frame)
	Skin.Floating(exchange)
	exchange:SetSize(698, 452)
	exchange:SetPoint("CENTER")
	exchange:SetFrameStrata("FULLSCREEN_DIALOG")
	exchange:EnableMouse(true)
	StylePane(exchange)
	Section(exchange, "GSE exchange")
	tinsert(UISpecialFrames, "MacroVaultProGSEExchange")
	self.gseExchange = exchange

	local importing = CreateFrame("Frame", nil, exchange)
	importing:SetPoint("TOPLEFT", 12, -45)
	importing:SetPoint("BOTTOMRIGHT", -12, 12)
	local exporting = CreateFrame("Frame", nil, exchange)
	exporting:SetPoint("TOPLEFT", 12, -45)
	exporting:SetPoint("BOTTOMRIGHT", -12, 12)
	exchange.importing, exchange.exporting = importing, exporting
	local import = self:MakeButton(exchange, "Import", 82, function() self:OpenGSEExchange("import") end)
	local export = self:MakeButton(exchange, "Export", 82, function() self:OpenGSEExchange("export") end)
	local close = self:MakeButton(exchange, "Close", 24, function() exchange:Hide() end)
	close:SetPoint("TOPRIGHT", -12, -7)
	export:SetPoint("RIGHT", close, "LEFT", -7, 0)
	import:SetPoint("RIGHT", export, "LEFT", -6, 0)
	exchange.import, exchange.export = import, export

	local help = Text(importing, 13, MUTED)
	help:SetPoint("TOPLEFT")
	help:SetWidth(670)
	help:SetText("Paste a GSE 3 sequence or collection, then choose a version to preview. Import opens a separate Maker draft.")
	local incoming = self:MakeEditBox(importing, 539, 28)
	incoming:SetPoint("TOPLEFT", 0, -34)
	incoming:SetMaxLetters(MV.GSE_SHARE_LIMIT + 1)
	exchange.incoming = incoming
	local read = self:MakeButton(importing, "Read share", 123, function()
		self:MakerRun("read GSE share", self.ReadGSEExchange)
	end)
	read:SetPoint("LEFT", incoming, "RIGHT", 8, 0)
	read:SetHeight(28)
	incoming:SetScript("OnEnterPressed", function()
		self:MakerRun("read GSE share", self.ReadGSEExchange)
		incoming:ClearFocus()
	end)
	incoming:SetScript("OnTextChanged", function(_, userInput)
		if not userInput then return end
		exchange.versions:SetItems({})
		self:SelectGSEVersion(nil)
		exchange.importStatus:SetText("Read the share to list its sequence versions.")
	end)

	local list = CreateFrame("Frame", nil, importing)
	list:SetPoint("TOPLEFT", 0, -78)
	list:SetSize(249, 261)
	StylePane(list, "sidebar")
	exchange.versions = self:CreateList(list, 45)
	exchange.versions:SetEmptyText("Sequence versions appear here.")
	local preview = CreateFrame("Frame", nil, importing)
	preview:SetPoint("TOPLEFT", list, "TOPRIGHT", 9, 0)
	preview:SetPoint("BOTTOMRIGHT", importing, "TOPRIGHT", 0, -339)
	Card(preview, "scrim")
	local _, _, setPreview = CreateBodyView(preview, 12)
	exchange.setPreview = setPreview
	local importStatus = Text(importing, 13, MUTED)
	importStatus:SetPoint("BOTTOMLEFT", 0, 7)
	importStatus:SetWidth(384)
	exchange.importStatus = importStatus
	local function openDraft(mode)
		self:MakerRun("open GSE draft", function(ui)
			local ok, result = MV:ImportGSEVersion(exchange.selected, mode)
			if not ok then
				importStatus:SetText(result)
				return
			end
			exchange:Hide()
			ui:FinishMakerDraftChange()
			ui:SetStatus(("Imported %s for %s."):format(result, mode == "native" and "click sequence" or "GSE"),
				false, "success")
		end)
	end
	local open = self:MakeButton(importing, "Open for GSE", 119, function() openDraft("press") end)
	open:SetPoint("BOTTOMRIGHT", 0, 4)
	open:SetHeight(35)
	open:SetEnabled(false)
	exchange.open = open
	local native = self:MakeButton(importing, "Open click draft", 141, function() openDraft("native") end)
	native:SetPoint("RIGHT", open, "LEFT", -8, 0)
	native:SetHeight(35)
	native:SetEnabled(false)
	Primary(native)
	exchange.native = native

	local explanation = Text(exporting, 14, MUTED)
	explanation:SetPoint("TOPLEFT")
	explanation:SetWidth(670)
	explanation:SetText("Each Maker node becomes one GSE press. Choose the order and how many times GSE runs the group before the next cycle.")
	local orders = {}
	exchange.orders = orders
	local orderLabels = { "Sequential", "Priority", "Reverse priority" }
	for index, order in ipairs(MV.GSE_ORDERS) do
		local button = self:MakeButton(exporting, orderLabels[index], 149, function()
			exchange.order = order
			for choice, chip in pairs(orders) do chip:SetActive(choice == order) end
			exchange.outgoing:SetText("")
			exchange.exportStatus:SetText("Build the share after choosing your options.")
		end)
		if index == 1 then button:SetPoint("TOPLEFT", 0, -63)
		else button:SetPoint("LEFT", orders[MV.GSE_ORDERS[index - 1]], "RIGHT", 7, 0) end
		button:SetHeight(32)
		orders[order] = button
	end
	exchange.order = "Sequential"
	orders.Sequential:SetActive(true)
	local loopLabel = Text(exporting, 14, TEXT)
	loopLabel:SetPoint("TOPLEFT", 0, -116)
	loopLabel:SetText("Loop copies (1–20)")
	local repeatBox = self:MakeEditBox(exporting, 74, 27)
	repeatBox:SetPoint("LEFT", loopLabel, "RIGHT", 10, 0)
	repeatBox:SetMaxLetters(2)
	repeatBox:SetText("1")
	local pauseLabel = Text(exporting, 14, TEXT)
	pauseLabel:SetPoint("TOPLEFT", 0, -154)
	pauseLabel:SetText("Pause presses after the group (2–12)")
	local pauseBox = self:MakeEditBox(exporting, 74, 27)
	pauseBox:SetPoint("LEFT", pauseLabel, "RIGHT", 10, 0)
	pauseBox:SetMaxLetters(2)
	exchange.repeatBox, exchange.pauseBox = repeatBox, pauseBox
	local outgoing = self:MakeEditBox(exporting, 670, 33)
	outgoing:SetPoint("TOPLEFT", 0, -204)
	outgoing:SetMaxLetters(MV.GSE_SHARE_LIMIT)
	exchange.outgoing = outgoing
	local exportStatus = Text(exporting, 14, MUTED)
	exportStatus:SetPoint("TOPLEFT", 0, -252)
	exportStatus:SetWidth(670)
	exchange.exportStatus = exportStatus
	for _, field in ipairs({ repeatBox, pauseBox }) do
		field:SetScript("OnTextChanged", function(_, userInput)
			if userInput then outgoing:SetText(""); exportStatus:SetText("Build the share after choosing your options.") end
		end)
	end
	local enablePress = self:MakeButton(exporting, "Use GSE run mode", 165, function()
		MV:SetMakerMode("press")
		self:RefreshMaker()
		exportStatus:SetText("This draft now opens GSE export from Maker’s main action.")
	end)
	enablePress:SetPoint("BOTTOMLEFT", 0, 4)
	enablePress:SetHeight(35)
	local build = self:MakeButton(exporting, "Build share", 126, function()
		self:MakerRun("encode GSE share", self.GenerateGSEShare)
	end)
	build:SetPoint("BOTTOMRIGHT", 0, 4)
	build:SetHeight(35)
	Primary(build)
	exchange:SetScript("OnHide", function()
		for _, field in ipairs({ incoming, outgoing, repeatBox, pauseBox }) do field:ClearFocus() end
	end)
	return exchange
end

function UI:OpenGSEExchange(mode)
	if self.makerShare then self.makerShare:Hide() end
	if self.makerActionEditor then self.makerActionEditor:Hide() end
	if self.makerPickupGrid then self.makerPickupGrid:Hide() end
	local exchange = self.gseExchange or self:BuildGSEExchange()
	local importing = mode ~= "export"
	showIf(exchange.importing, importing)
	showIf(exchange.exporting, not importing)
	exchange.import:SetActive(importing)
	exchange.export:SetActive(not importing)
	exchange:Show()
	if importing then
		exchange.outgoing:ClearFocus()
		exchange.importStatus:SetText(exchange.selected and exchange.importStatus:GetText() or "Paste a share and click Read share.")
		exchange.incoming:SetFocus()
	else
		exchange.incoming:ClearFocus()
		local options = MV:ReadMakerGSEOptions(MV:GetMaker().gse)
		exchange.order = options.order
		for order, chip in pairs(exchange.orders) do chip:SetActive(order == options.order) end
		exchange.repeatBox:SetText(tostring(options.copies))
		exchange.pauseBox:SetText(options.pause > 0 and tostring(options.pause) or "")
		exchange.outgoing:SetText("")
		exchange.exportStatus:SetText("Build the share, then press Ctrl+C to copy it.")
	end
end

-- The share string is copied and pasted using the client's edit box.
function UI:BuildMakerShare()
	if self.makerShare then return self.makerShare end

	local frame = CreateFrame("Frame", "MacroVaultProShareFrame", UIParent)
	Skin.Floating(frame)
	frame:SetSize(530, 306)
	frame:SetFrameStrata("FULLSCREEN_DIALOG")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:SetPoint("CENTER", self.frame or UIParent, "CENTER", 0, 0)
	frame:Hide()
	StylePane(frame)
	tinsert(UISpecialFrames, "MacroVaultProShareFrame")

	local header = Text(frame, 11, TEXT)
	header:SetPoint("TOPLEFT", 12, -10)
	header:SetText("Share this sequence")
	local exchange = self:MakeButton(frame, "GSE exchange", 124, function()
		self:MakerRun("open GSE exchange", self.OpenGSEExchange, "import")
	end)
	exchange:SetPoint("TOPRIGHT", -12, -6)

	local hint = Text(frame, 10, MUTED)
	hint:SetPoint("TOPLEFT", 12, -28)
	hint:SetWidth(506)
	hint:SetText("Copy share selects the current sequence. Press Ctrl+C to copy or Ctrl+V here to paste.")

	local box = CreateFrame("EditBox", nil, frame)
	box:SetPoint("TOPLEFT", 12, -60)
	box:SetPoint("BOTTOMRIGHT", -12, 106)
	box:SetMultiLine(true)
	box:SetAutoFocus(false)
	Skin.Font(box, 11, "")
	Skin.Paint(box, TEXT, "SetTextColor")
	box:SetTextInsets(8, 8, 6, 6)
	box:SetMaxLetters(MV.MAKER_SHARE_MAX + 3 + MV.MAKER_MAX_STEPS)
	Card(box, "scrim")
	box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	-- Editing the box abandons a pending question: the next Load reads the text
	-- that is there now, and asks again if it would still replace something.
	box:SetScript("OnTextChanged", function(_, userInput)
		if userInput then self:RefreshMakerSharePreview() end
	end)

	local previewPane = CreateFrame("Frame", nil, frame)
	previewPane:SetPoint("TOPLEFT", 12, -208)
	previewPane:SetPoint("TOPRIGHT", -12, -208)
	previewPane:SetHeight(35)
	local preview = Text(previewPane, 11, TEXT)
	preview:SetPoint("TOPLEFT")
	preview:SetWidth(474)
	self.makerSharePreview = preview
	local function showMissing(button)
		GameTooltip:SetOwner(button, "ANCHOR_LEFT")
		GameTooltip:SetText("Unavailable saved macros", 1, 1, 1)
		for _, entry in ipairs(self.makerShareMissing or {}) do
			GameTooltip:AddLine(entry, unpack(MUTED))
		end
		GameTooltip:Show()
	end
	local missingButton = self:MakeButton(previewPane, "Unavailable", 24, showMissing)
	missingButton:SetPoint("TOPRIGHT")
	missingButton:SetActionIcon(glyph("info"))
	missingButton:SetScript("OnEnter", showMissing)
	missingButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
	missingButton:Hide()
	self.makerShareMissingButton = missingButton

	local status = Text(frame, 10, MUTED)
	status:SetPoint("BOTTOMLEFT", 12, 40)
	status:SetWidth(506)
	status:SetText("")

	local copy = self:MakeButton(frame, "Copy share", 98, function() self:CopyMakerShare() end)
	copy:SetPoint("BOTTOMLEFT", 12, 8)
	local clear = self:MakeButton(frame, "Clear", 68, function()
		box:SetText("")
		self:RefreshMakerSharePreview()
		box:SetFocus()
	end)
	clear:SetPoint("LEFT", copy, "RIGHT", 6, 0)

	local load = self:MakeButton(frame, "Replace current", 132, function() self:LoadMakerShare() end)
	load:SetPoint("LEFT", clear, "RIGHT", 6, 0)
	self.makerShareLoad = load
	local newDraft = self:MakeButton(frame, "New draft", 100, function() self:LoadMakerShareDraft() end)
	newDraft:SetPoint("LEFT", load, "RIGHT", 6, 0)
	Primary(newDraft)

	local close = self:MakeButton(frame, "Close", 74, function() frame:Hide() end)
	close:SetPoint("BOTTOMRIGHT", -12, 8)
	frame:SetScript("OnHide", function() box:ClearFocus() end)

	self.makerShare = frame
	self.makerShareBox = box
	self.makerShareStatus = status
	return frame
end

function UI:ShareMaker()
	if self.makerPickupGrid then self.makerPickupGrid:Hide() end
	local frame = self:BuildMakerShare()
	self:ResetMakerShareLoad()
	local maker = MV:GetMaker()
	local text = MV:ExportMakerString(maker, true)

	frame:Show()
	frame:Raise()
	self.makerShareBox:SetText(text)
	self:RefreshMakerSharePreview()
	self.makerShareBox:SetFocus()
	self.makerShareBox:HighlightText()
	self.makerShareStatus:SetText(("%d %s, %d characters - selected, press Ctrl+C."):format(
		#maker.steps, #maker.steps == 1 and "step" or "steps", #text))
	self.makerShareStatus:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
end

function UI:CopyMakerShare()
	local box = self.makerShareBox
	if not box then return end

	self:ResetMakerShareLoad()
	local text = MV:ExportMakerString(nil, true)
	box:SetText(text)
	self:RefreshMakerSharePreview()
	box:SetFocus()
	box:HighlightText()
	self.makerShareStatus:SetText(("%d characters - press Ctrl+C to copy."):format(#text))
	self.makerShareStatus:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
end

-- Load replaces the whole sequence, so it asks first. Reading the string before
-- the question means a paste that does not read cleanly is reported straight
-- away; copying, editing the box or a failed read puts the button back to Load,
-- so the question can only be answered by pressing it again.
function UI:ResetMakerShareLoad()
	self.makerSharePending = nil
	if self.makerShareLoad then self.makerShareLoad:SetLabel("Replace current") end
end

function UI:RefreshMakerSharePreview()
	self:ResetMakerShareLoad()
	local text = MV.trim(self.makerShareBox:GetText())
	local spec, why = MV:ReadMakerString(text)
	self.makerShareStatus:SetText("")
	self.makerShareMissing = nil
	self.makerShareMissingButton:Hide()
	self.makerSharePreview:SetTextColor(unpack(spec and TEXT or MUTED))
	if not spec then
		self.makerSharePreview:SetText(text == "" and "Paste a sequence to preview its contents." or why)
		return
	end
	local spells, items = 0, 0
	local missing = {}
	for _, step in ipairs(spec.steps) do
		if step.kind == "spell" then
			spells = spells + 1
		elseif step.kind == "item" then
			items = items + 1
		elseif step.kind == "macro" and not MV:MakerFindMacro(step.value, step.scope) then
			missing[#missing + 1] = ("%s (%s)"):format(step.value,
				step.scope == "char" and "character" or step.scope == "account" and "account" or "any scope")
		end
	end
	local function quantity(count, noun)
		return ("%d %s%s"):format(count, noun, count == 1 and "" or "s")
	end
	self.makerSharePreview:SetText(("%s  ·  %s  ·  %s  ·  %s  ·  %s\nNew draft name  %s"):format(
		spec.name, spec.mode == "sequence" and "Sequence" or spec.mode == "press" and "GSE presses"
			or spec.mode == "native" and "Click sequence" or "Priority",
		quantity(#spec.steps, "step"),
		quantity(spells, "spell"), quantity(items, "item"), MV:MakerImportLabel(spec.name)))
	if #missing > 0 then
		self.makerShareMissing = missing
		self.makerShareMissingButton:Show()
		local extra = #missing > 2 and (" and %d more"):format(#missing - 2) or ""
		self.makerShareStatus:SetText(("Unavailable  %s%s"):format(table.concat(missing, ", ", 1, math.min(#missing, 2)), extra))
		Skin.Paint(self.makerShareStatus, ACCENT, "SetTextColor")
	end
end

function UI:LoadMakerShareDraft()
	local ok, label = MV:ImportMakerAsDraft(self.makerShareBox:GetText())
	if not ok then
		self.makerShareStatus:SetText(label)
		Skin.Paint(self.makerShareStatus, CORAL, "SetTextColor")
		return
	end
	self.makerShare:Hide()
	self:FinishMakerDraftChange()
	self:SetStatus(("Imported as %s."):format(label), false, "success")
end

function UI:LoadMakerShare()
	local box = self.makerShareBox
	if not box then return end

	local text = box:GetText()
	local spec, why = MV:ReadMakerString(text)
	if not spec then
		self:ResetMakerShareLoad()
		self.makerShareStatus:SetText(tostring(why))
		self.makerShareStatus:SetTextColor(1, 0.5, 0.45)
		return
	end

	local maker = MV:GetMaker()
	if #maker.steps > 0 and self.makerSharePending ~= text then
		self.makerSharePending = text
		if self.makerShareLoad then self.makerShareLoad:SetLabel("Replace?") end
		self.makerShareStatus:SetText(("This replaces your %d steps. Press Replace? to go ahead, or Close to keep them."):format(
			#maker.steps))
		Skin.Paint(self.makerShareStatus, ACCENT, "SetTextColor")
		return
	end

	self:ResetMakerShareLoad()
	box:ClearFocus()

	local loaded, missing = MV:ApplyMakerString(spec)
	self:RefreshMaker()

	local message = ("Loaded %d %s."):format(loaded, loaded == 1 and "step" or "steps")
	if #missing > 0 then
		-- The strip under the box holds two lines. "12 macros missing:" is short
		-- enough to name three of them and count the rest: even twelve missing
		-- sixteen-character names stay at 100 characters, two lines at the
		-- conservative wrap the harness measures.
		local named = {}
		for i = 1, math.min(#missing, 3) do named[i] = missing[i] end
		local rest = #missing - #named
		message = message .. (" %d %s missing: %s%s."):format(
			#missing, #missing == 1 and "macro" or "macros",
			table.concat(named, ", "), rest > 0 and (" and %d more"):format(rest) or "")
	end

	self.makerShareStatus:SetText(message)
	self.makerShareStatus:SetTextColor(MUTED[1], MUTED[2], MUTED[3])
	self:SetStatus("Sequence loaded - " .. message)
end
