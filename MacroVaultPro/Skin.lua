-- MacroVaultPro visual primitives. Each interactive surface owns its paint so
-- client button templates cannot place a state texture over its label.
local ADDON_NAME, MV = ...
local Skin = {}
MV.Skin = Skin

-- Resolved by Polestar 0.4.3.1 with both the Aurora scheme and skin selected.
-- The original fixture compares these values with Theme.Palette().
Skin.colors = {
	accent = { 69/255, 242/255, 199/255, 1 },
	accentLine = { 69/255, 242/255, 199/255, 166/255 },
	bg = { 9/255, 12/255, 28/255, 247/255 },
	border = { 220/255, 1, 244/255, 0.12 },
	control = { 21/255, 26/255, 55/255, 1 },
	divider = { 69/255, 242/255, 199/255, 51/255 },
	footer = { 7/255, 9/255, 22/255, 1 },
	hover = { 69/255, 242/255, 199/255, 20/255 },
	icon = { 195/255, 204/255, 230/255, 1 },
	manual = { 0.78, 0.68, 1, 1 },
	onAccent = { 2/255, 19/255, 14/255, 1 },
	panel = { 13/255, 17/255, 39/255, 250/255 },
	scrim = { 3/255, 5/255, 13/255, 1 },
	selected = { 69/255, 242/255, 199/255, 38/255 },
	sidebar = { 5/255, 7/255, 15/255, 1 },
	sky = { 16/255, 15/255, 51/255, 1 },
	success = { 0.42, 0.85, 153/255, 1 },
	text = { 242/255, 246/255, 1, 1 },
	textDim = { 195/255, 204/255, 230/255, 1 },
	windowBorder = { 44/255, 36/255, 104/255, 1 },
}
local C = Skin.colors
local theme = Polestar and Polestar.Theme
local widgets = Polestar and Polestar.Widgets
local roles = {
    danger = "danger", accent = "accent", accentLine = "accent", bg = "bg", border = "border",
    control = "control", divider = "divider", footer = "footer", hover = "hover",
    icon = "textDim", manual = "accent", onAccent = "onAccent", panel = "panel",
    scrim = "inputBg", selected = "selected", sidebar = "sidebar", sky = "panel",
    success = "success", text = "text", textDim = "textDim", windowBorder = "border",
}

function Skin.Paint(region, color, method, alpha)
    if widgets then
        for key, value in pairs(C) do
            if roles[key] and (value == color or (value[1] == color[1] and value[2] == color[2]
                and value[3] == color[3] and value[4] == color[4])) then
                if method == "SetColorTexture" then region:SetColorTexture(1, 1, 1, 1) end
                widgets.Color(region, roles[key], alpha)
                return
            end
        end
        widgets.Uncolor(region)
    end
    region[method](region, color[1], color[2], color[3], alpha or color[4])
end

function Skin.ReduceMotion()
    return theme and theme.ReduceMotion()
end

function Skin.Focus(box, focused)
    if theme then theme.SetFocused(box, focused) end
end

function Skin.SelectTab(tab, selected)
    if theme then
        if not tab.psVaultTab then
            tab.psVaultTab = true
            theme.Skin(tab, "tab")
        end
        theme.SetTabSelected(tab, selected)
    end
end

function Skin.Tooltip(owner, anchor, title, lines)
    if not widgets then return false end
    widgets.Tooltip(owner, anchor, title, lines)
    return true
end
C.danger = { 1, 0.52, 0.45, 1 }
C.transparent = { 0, 0, 0, 0 }
Skin.actionBorder = { 74/255, 94/255, 127/255, 1 }
local MEDIA = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\Aurora\\"
local GLYPHS = MEDIA .. "Glyphs\\"
local FONT = MEDIA .. "Inter-Medium.ttf"
local SEMIBOLD = MEDIA .. "Inter-SemiBold.ttf"
Skin.font = FONT

function Skin.Font(region, size, flags, semibold)
    if widgets then
        local role = size >= 23 and "title" or semibold and "heading" or "body"
        widgets.Painter(region, function(self)
            local path, points, outline = theme.FontSpec(role)
            local _, baseline = theme.FontSpec(role, 1)
            self:SetFont(path, math.max(8, size * points / baseline), flags ~= "" and flags or outline)
        end)
        return
    end
	if region:SetFont(semibold and SEMIBOLD or FONT, size, flags or "") == false then
		region:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, flags or "")
	end
end
local PORTRAIT = ForeverPixels and ForeverPixels.logo or "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\icon.tga"
local UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
Skin.PORTRAIT = PORTRAIT
Skin.ICON_UNKNOWN = UNKNOWN_ICON

function Skin.Glyph(name)
	return theme and theme.Media(name) or GLYPHS .. name .. ".tga"
end

function Skin.IsGlyph(file)
	return type(file) == "string" and (file:sub(1, #GLYPHS) == GLYPHS or file:find("Interface\\AddOns\\Polestar\\Media\\UI\\", 1, true) == 1)
end

function Skin.TintGlyph(texture, color)
	Skin.Paint(texture, color or C.icon, "SetVertexColor")
end

-- Workbench actions use Aurora glyphs. Spells, macros and items supply
-- their own game artwork when creating or updating a node.
local ACTION_ICONS = {
	{ "delete", "cross" }, { "remove", "cross" }, { "clear", "cross" },
	{ "undo", "reload" }, { "reload", "reload" },
	{ "previous", "chevron-left" }, { "next", "chevron-right" },
	{ "pick up", "icon-interact" }, { "build", "icon-craft" },
	{ "make a macro", "icon-craft" }, { "add to maker", "icon-skill" },
	{ "duplicate", "layers" }, { "copy", "layers" }, { "saved macro", "icon-note" },
	{ "browse presets", "guides" }, { "customize", "sliders" }, { "edit", "icon-note" },
	{ "block", "layers" }, { "save", "check" }, { "create", "plus" }, { "new macro", "plus" },
	{ "macro ui", "window" }, { "macros", "layers" }, { "spells", "bolt" },
	{ "skills", "link" }, { "syntax", "icon-note" }, { "add value", "plus" },
	{ "insert", "plus" }, { "commands", "icon-note" }, { "tokens", "key" },
	{ "lua", "bolt" }, { "objects", "layers" }, { "examples", "guides" },
	{ "my class", "icon-skill" }, { "class packs", "icon-group" }, { "general", "guides" },
	{ "open macrovaultpro", "house" }, { "share", "link" }, { "diagnostic", "sliders" },
	{ "error log", "bug" }, { "sound", "speaker" }, { "rumble", "gamepad" },
	{ "reduce motion", "sliders" }, { "conditions", "sliders" }, { "runs:", "bolt" },
	{ "account", "icon-group" }, { "character", "icon-use" }, { "target", "qol-target" },
	{ "mouseover", "move" }, { "focus", "eye" }, { "player", "icon-use" },
	{ "cursor", "move" }, { "combat", "bolt" }, { "harm", "cross" },
	{ "alive", "check" }, { "exists", "eye" }, { "no mod", "key" },
	{ "utility", "gear" }, { "development", "bug" }, { "all", "layers" },
	{ "seconds", "hourglass" }, { "close", "close" }, { "cancel", "close" },
	{ "guide", "guides" }, { "run", "bolt" },
}

function Skin.ResolveActionIcon(text)
	local lowered = tostring(text or ""):lower()
	if lowered == "x" then return Skin.Glyph("close") end
	for _, entry in ipairs(ACTION_ICONS) do
		if lowered:find(entry[1], 1, true) then return Skin.Glyph(entry[2]) end
	end
	return Skin.Glyph("info")
end

function Skin.Panel(frame, edgeWidth, edgeLayer, kind, base)
	if theme and kind then theme.Skin(frame, kind) end
	edgeWidth = edgeWidth or 1
	edgeLayer = edgeLayer or "BORDER"
	local function strip(first, second, inset)
		local region = frame:CreateTexture(nil, edgeLayer)
		region:SetPoint(first, 0, -(inset or 0))
		region:SetPoint(second, 0, inset or 0)
		return region
	end

	local fill = frame:CreateTexture(nil, "BACKGROUND")
	fill:SetAllPoints()
	local top = strip("TOPLEFT", "TOPRIGHT")
	local bottom = strip("BOTTOMLEFT", "BOTTOMRIGHT")
	local left = strip("TOPLEFT", "BOTTOMLEFT", edgeWidth)
	local right = strip("TOPRIGHT", "BOTTOMRIGHT", edgeWidth)
	top:SetHeight(edgeWidth)
	bottom:SetHeight(edgeWidth)
	left:SetWidth(edgeWidth)
	right:SetWidth(edgeWidth)

	local surface = { top = top, bottom = bottom, left = left, right = right }
	function surface:SetColorTexture(...)
		local color = {...}
        if theme and kind and base and color[1] == base[1] and color[2] == base[2]
            and color[3] == base[3] and color[4] == base[4] then color = C.transparent end
        Skin.Paint(fill, color, "SetColorTexture")
	end
	function surface:SetBorderColor(...)
		Skin.Paint(top, {...}, "SetColorTexture")
		Skin.Paint(bottom, {...}, "SetColorTexture")
		Skin.Paint(left, {...}, "SetColorTexture")
		Skin.Paint(right, {...}, "SetColorTexture")
	end
	surface:SetColorTexture(unpack(C.panel))
	surface:SetBorderColor(unpack(theme and kind and C.transparent or C.border))
	return surface
end

function Skin.Floating(frame)
    if not widgets then return end
    local ground = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    ground:SetAllPoints(frame)
    widgets.Painter(ground, function(texture)
        local red, green, blue = theme.Color("panel")
        texture:SetColorTexture(red, green, blue, 1)
    end)
end

function Skin.ActionIcon(owner, file, size, texture)
	size = size or 18
	local icon = texture or owner:CreateTexture(nil, "ARTWORK")
	icon:SetSize(size, size)
	Skin.SetIcon(icon, file or UNKNOWN_ICON)

	-- Draw the rim as solid strips so every side stays visible at fractional UI scales.
	local ring = CreateFrame("Frame", nil, owner)
	ring:SetSize(size + 4, size + 4)
	ring:SetPoint("CENTER", icon)
	local surface = Skin.Panel(ring, 2, "OVERLAY")
	surface:SetColorTexture(unpack(C.transparent))
	function ring:SetBorderColor(...)
		surface:SetBorderColor(...)
	end
	ring:SetBorderColor(unpack(Skin.actionBorder))

	local glow = owner:CreateTexture(nil, "HIGHLIGHT")
	glow:SetColorTexture(unpack(C.hover))
	glow:SetAllPoints(icon)
	return icon, ring, glow
end

local function Gradient(texture, direction, first, last)
	texture:SetColorTexture(1, 1, 1, 1)
	if type(texture.SetGradient) == "function" and CreateColor then
		texture:SetGradient(direction, CreateColor(unpack(first)), CreateColor(unpack(last)))
	elseif type(texture.SetGradientAlpha) == "function" then
		texture:SetGradientAlpha(direction, first[1], first[2], first[3], first[4], unpack(last))
	else
		texture:SetColorTexture(unpack(first))
	end
end

function Skin.BandRule(line)
	if theme then Skin.Paint(line, C.accentLine, "SetColorTexture") return end
	Gradient(line, "HORIZONTAL", { 0.27, 0.95, 0.78, 0.75 }, { 0.62, 0.45, 1, 0.75 })
end

local function AuroraLight(frame, surface, bandHeight)
	local teal, violet = { 0.27, 0.95, 0.78, 0.95 }, { 0.62, 0.45, 1, 0.95 }
	local tealFoot, violetFoot = { 0.27, 0.95, 0.78, 0.18 }, { 0.62, 0.45, 1, 0.30 }
	Gradient(surface.top, "HORIZONTAL", teal, violet)
	Gradient(surface.bottom, "HORIZONTAL", tealFoot, violetFoot)
	Gradient(surface.left, "VERTICAL", tealFoot, teal)
	Gradient(surface.right, "VERTICAL", violetFoot, violet)

	local sky = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	sky:SetPoint("TOPLEFT", 1, -1)
	sky:SetPoint("TOPRIGHT", -1, -1)
	sky:SetHeight(bandHeight)
	Gradient(sky, "HORIZONTAL", C.sky, C.bg)

	local curtain = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
	curtain:SetAllPoints(sky)
	curtain:SetTexture(MEDIA .. "curtain.tga")
	curtain:SetBlendMode("ADD")
	curtain:SetVertexColor(1, 1, 1, 0.85)
	frame.auroraCurtain = curtain
end

function Skin.SetIcon(texture, file)
	if texture:SetTexture(file) == false then texture:SetTexture(UNKNOWN_ICON) end
	if Skin.IsGlyph(file) then
		texture:SetTexCoord(0, 1, 0, 1)
		Skin.TintGlyph(texture)
	else
		texture:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		texture:SetVertexColor(1, 1, 1, 1)
	end
end

function Skin.Label(parent, size, layer)
	local label = parent:CreateFontString(nil, layer or "ARTWORK")
	Skin.Font(label, size, "", size >= 15)
	Skin.Paint(label, C.text, "SetTextColor")
	return label
end

function Skin.Window(name, width, height, titleText, bandHeight)
	local frame = CreateFrame("Frame", name, UIParent)
	frame:SetSize(width, height)
	if theme then
        theme.Skin(frame, "window")
    else
        local surface = Skin.Panel(frame)
        surface:SetColorTexture(unpack(C.bg))
        AuroraLight(frame, surface, bandHeight)
    end
	local mark = frame:CreateTexture(nil, "ARTWORK")
	mark:SetSize(32, 32)
	mark:SetPoint("TOPLEFT", 16, -13)
	if ForeverPixels then
        ForeverPixels.PaintLogo(widgets, mark, "accent")
    else
        Skin.SetIcon(mark, PORTRAIT)
    end
	frame.title = Skin.Label(frame, 26, "OVERLAY")
	frame.title:SetPoint("LEFT", mark, "RIGHT", 11, 0)
	frame.title:SetText(titleText)
	frame:Hide()
	frame:SetFrameStrata("DIALOG")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	return frame
end
