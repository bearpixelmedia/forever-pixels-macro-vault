local _, FP = ...
local mediaNames
local catalogRegistered
local wordmarks = { wordmark = true, ["wordmark-small"] = true }
local mediaColors = { emblem = "accent", watermark = "textMuted",
    wordmark = "text", ["wordmark-small"] = "text" }

local function keys(values)
    local result = {}
    for key in pairs(values or {}) do result[#result + 1] = key end
    table.sort(result)
    return result
end

local function action(label, button, click, help)
    return { kind = "button", label = label, button = button, onClick = click, help = help, wide = true }
end

local function localControl(kind, label, default, fields)
    local value = default
    fields.kind, fields.label = kind, label
    fields.get = function() return value end
    fields.set = function(nextValue)
        value = nextValue
        if nextValue == nil then value = default end
    end
    return fields
end

local function skinChoices(theme)
    theme.SkinChoices() -- Discover and initialize installed skin packs.
    local choices = {}
    local function add(id, title, variant, note)
        choices[#choices + 1] = {
            value = variant and id .. ":" .. variant or id, label = title, note = note,
            draw = function(card) theme.DrawSkinCard(card, id, variant, true) end,
        }
    end
    for _, id in ipairs(theme.SKIN_ORDER or {}) do
        local info = theme.SkinInfo(id)
        if info then
            add(id, info.name, nil, info.desc)
            for _, variant in ipairs(theme.SkinVariants(id) or {}) do
                add(id, info.name .. " / " .. variant.name, variant.id, variant.desc)
            end
        end
    end
    return choices
end

local function palette(ps, mode, parent, mediaPage)
    local W, house = ps.Widgets, ps.House or {}
    local frame = CreateFrame("Frame", nil, parent)
    local items = {}
    if mode == "Typography" then
        for _, role in ipairs(keys(house.ROLES)) do
            local sample = W.Text(frame, role, "text")
            sample:SetText(role .. "  The road to Brill")
            items[#items + 1] = sample
        end
    elseif mode == "Media" then
        for index = (mediaPage - 1) * 24 + 1, math.min(mediaPage * 24, #mediaNames) do
            local name = mediaNames[index]
            local cell = CreateFrame("Frame", nil, frame)
            local art = W.Tex(cell, "ARTWORK", name, mediaColors[name])
            if name == "emblem-hot" then art:SetVertexColor(1, 0.93, 0.76) end
            local label = W.Text(cell, "caption", "text")
            label:SetText(name:match("([^\\]+)$") or name)
            if wordmarks[name] then
                art:SetSize(192, 24)
                art:SetPoint("TOPLEFT", cell, "TOPLEFT")
                label:SetPoint("BOTTOMLEFT", cell, "BOTTOMLEFT")
            else
                art:SetSize(24, 24)
                art:SetPoint("LEFT", cell, "LEFT")
                label:SetPoint("LEFT", cell, "LEFT", 30, 0)
            end
            items[#items + 1] = cell
        end
    else
        local tokens = { accent = true }
        for _, scheme in pairs(house.SCHEMES or {}) do
            for name in pairs(scheme) do tokens[name] = true end
        end
        for name in pairs(house.SHARED or {}) do tokens[name] = true end
        for _, token in ipairs(keys(tokens)) do
            local cell = CreateFrame("Frame", nil, frame)
            local mark = W.Fill(cell, token, "ARTWORK")
            mark:ClearAllPoints()
            mark:SetSize(15, 15)
            mark:SetPoint("LEFT", cell, "LEFT")
            local label = W.Text(cell, "caption", "text")
            label:SetPoint("LEFT", cell, "LEFT", 22, 0)
            label:SetText(token)
            items[#items + 1] = cell
        end
    end
    function frame:Layout(width)
        local minimum = mode == "Typography" and 250 or (mode == "Media" and 200 or 125)
        local columns = math.max(1, math.floor(width / minimum))
        local step = mode == "Palette" and 22 or 36
        local height = math.max(step, math.ceil(#items / columns) * step + 6)
        self:SetSize(width, height)
        for index, item in ipairs(items) do
            local slot = index - 1
            item:ClearAllPoints()
            item:SetPoint("TOPLEFT", self, "TOPLEFT", slot % columns * (width / columns), -math.floor(slot / columns) * step)
            item:SetWidth(width / columns - 4)
            if mode ~= "Typography" then item:SetHeight(step) end
        end
        return height
    end
    return frame
end

local function playground(ps, parent)
    local W, maps = ps.Widgets, ps.Maps
    local frame = CreateFrame("Frame", nil, parent)
    local entries = {}
    local function place(widget, width)
        entries[#entries + 1] = { widget = widget, width = width }
        return widget
    end
    local progress = W.ProgressLine(frame, 5)
    local fraction = 0.25
    local function advance()
        fraction = fraction >= 1 and 0 or fraction + 0.25
        W.SetProgress(progress, fraction, progress:GetWidth(), true)
    end
    local function tooltip(owner)
        W.Tip(owner, "Polestar tooltip", { "This is the settings tooltip." })
    end
    local function gameTip(owner)
        W.Tooltip(owner, "ANCHOR_TOP", "Polestar game tooltip", { "This is the game tooltip." })
    end
    for _, style in ipairs({
        { "Standard", {} }, { "Primary", { primary = true } },
        { "Ghost", { ghost = true } }, { "Danger", { danger = true } },
    }) do
        style[2].width = 90
        local button = place(W.Button(frame, style[1], advance, style[2]), 90)
        button:HookScript("OnEnter", tooltip)
        button:HookScript("OnLeave", W.TipHide)
    end
    local unavailable = place(W.Button(frame, "Disabled", nil, { width = 90 }), 90)
    unavailable:Disable()
    place(W.Link(frame, "Link", advance), 55)
    local icon = place(W.IconButton(frame, "gear", 30, "Icon button", advance), 30)
    W.SetFramed(icon, "icon")
    local plated = place(W.Button(frame, "Plated", advance, { width = 90 }), 90)
    W.SetPlated(plated, "icon")
    local red = place(W.IconButton(frame, "close", 30, "Red framed icon button", advance), 30)
    W.SetFramed(red, "red")
    W.SetIconState(red, true, true)
    place(W.IconButton(frame, "search", 30, "Search icon", advance), 30)
    local checkbox = place(W.Checkbox(frame, advance), 32)
    checkbox:SetWidth(24)
    for _, kind in ipairs({ "accent", "success", "warning", "dungeon", "experimental", "default" }) do
        local chip = W.Chip(frame)
        place(chip, W.SetChip(chip, kind, kind))
    end
    local tooltipButton = place(W.Button(frame, "Game tooltip", nil, { width = 110 }), 110)
    tooltipButton:SetScript("OnEnter", gameTip)
    tooltipButton:SetScript("OnLeave", W.HideTooltip)
    if maps and maps.MinimapButtonFace then
        local minimap = CreateFrame("Button", nil, frame)
        maps.MinimapButtonFace(minimap)
        FP.PaintLogo(W, minimap.Icon, ps.Get("maps.minimapButtonIcon"))
        place(minimap, minimap:GetWidth())
        minimap:SetScript("OnClick", advance)
        minimap:SetScript("OnEnter", gameTip)
        minimap:SetScript("OnLeave", W.HideTooltip)
    end
    if ps.UI.Launcher and ps.UI.Launcher.Face then
        local launcher = CreateFrame("Button", nil, frame)
        ps.UI.Launcher.Face(launcher)
        FP.PaintLogo(W, launcher.Icon, ps.Get("ui.launcherIcon"))
        place(launcher, launcher:GetWidth())
        launcher:SetScript("OnClick", advance)
    end
    place(W.SearchBox(frame, "Search field"), 180)
    local copy = place(W.CopyBox(frame), 220)
    W.SetCopyText(copy, "Copyable sample text")
    local pillValue = true
    if W.PillSwitch then
        place(W.PillSwitch(frame, function() return pillValue end, function(value) pillValue = value end, "Pill switch"), 54)
    end
    local panel = place(W.RowPanel(frame), 180)
    panel:SetHeight(30)
    local heading = W.SectionHeader(panel)
    heading:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, 0)
    heading:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -10, 0)
    W.SetSection(heading, "Section header", 3)
    local info = place(W.InfoRow(frame, "Information row", "A read-only row with a value and a tooltip."), 250)
    info.Value:SetText("Ready")
    if W.PinControl then
        local pinned = false
        place(W.PinControl(frame, { kind = "toggle", key = "foreverpixels.demoPin", label = "Pinned control",
            get = function() return pinned end, set = function(value) pinned = value end }), 185)
    end
    if W.FolderTabs then
        local strip = place(CreateFrame("Frame", nil, frame), 250)
        strip:SetSize(250, 36)
        local tabs = {
            { key = "first", label = "First", icon = "gear", dot = "filled" },
            { key = "second", label = "Second", icon = "search", dot = "hollow" },
        }
        local band
        local function selectTab(value)
            band:Set(tabs, value)
        end
        band = W.FolderTabs(strip, tabs, { active = "first", onSelect = selectTab, width = 250 })
    end

    function frame:Layout(width)
        local x, y, rowHeight = 0, 0, 0
        for _, entry in ipairs(entries) do
            local item, w = entry.widget, math.min(entry.width, width)
            if x > 0 and x + w > width then
                x, y, rowHeight = 0, y + rowHeight + 8, 0
            end
            item:ClearAllPoints()
            item:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
            item:SetWidth(w)
            x, rowHeight = x + w + 8, math.max(rowHeight, item:GetHeight())
        end
        local height = y + rowHeight + 22
        progress:ClearAllPoints()
        progress:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(height - 10))
        progress:SetWidth(width)
        W.SetProgress(progress, fraction, width, false)
        self:SetSize(width, height)
        return height
    end
    return frame
end

function FP.RegisterDesignDemo(ps, register)
    if catalogRegistered then return end
    local W, theme, options = ps.Widgets, ps.Theme, ps.UI.Options
    if not (W and theme and options.Pages) then return end
    local function demo(key, section, controls, preview)
        register(ps, "demo." .. key, "Demo", section, controls, preview)
    end
    local sampleMode = "Controls"
    local mediaPage = 1
    local sample
    local function preview(parent)
        sample = CreateFrame("Frame", nil, parent)
        local samples = {}
        function sample:Layout(width)
            local key = sampleMode == "Media" and sampleMode .. mediaPage or sampleMode
            local child = samples[key]
            if not child then
                child = sampleMode == "Controls" and playground(ps, self) or palette(ps, sampleMode, self, mediaPage)
                samples[key] = child
            end
            for _, existing in pairs(samples) do existing:SetShown(existing == child) end
            child:SetPoint("TOPLEFT", self, "TOPLEFT")
            local height = child:Layout(width)
            self:SetSize(width, height)
            return height
        end
        return sample
    end
    local toggle = localControl("toggle", "Toggle and dependent states", true,
        { help = "Turn this off to disable the dependent dropdown." })
    local setToggle = toggle.set
    toggle.set = function(value)
        setToggle(value)
        if W.RefreshAll then W.RefreshAll() end
    end
    local styles = { { value = "a", label = "First choice" }, { value = "b", label = "Second choice" } }
    local dependent = localControl("dropdown", "Dependent dropdown", "a", { choices = styles, disabled = function()
        return not toggle.get()
    end })
    local samples = {
        { value = "Controls", label = "Buttons, fields, chips, and launchers" },
        { value = "Typography", label = "Every house typography role" },
        { value = "Palette", label = "House surfaces and semantic colors" },
        { value = "Media", label = "Bundled UI and skin textures" },
    }
    demo("controls", "Interactive component samples", {
        { kind = "dropdown", label = "Preview sample", choices = samples, get = function() return sampleMode end,
            set = function(value)
                sampleMode = value or "Controls"
                if sample then options.Select("foreverpixels", "Demo") end
            end },
        { kind = "slider", label = "Texture sheet page", min = 1, max = math.ceil(#mediaNames / 24), step = 1, release = true,
            get = function() return mediaPage end,
            set = function(value)
                mediaPage = value or 1
                sampleMode = "Media"
                if sample then options.Select("foreverpixels", "Demo") end
            end },
        toggle,
        dependent,
        localControl("slider", "Slider, numeric entry and reset", 50, { min = 0, max = 100, step = 5, format = "%d%%" }),
        action("Menu and command states", "Open menu", function()
            W.ShowMenu(options.frame, {
                { text = "Available", onClick = function() end },
                { text = "Selected", checked = true, icon = "gear", onClick = function() end },
                { separator = true },
                { text = "Disabled", disabled = true },
            })
        end),
        action("Standard dialog", "Open dialog", function()
            W.Modal({ title = "Polestar dialog", text = "Confirm or cancel this sample.", action = "Confirm" })
        end),
        { kind = "button", label = "Destructive confirmation styling", button = "Reset sample", icon = "reset",
            danger = true, confirm = true, confirmText = "This sample resets the demo toggle.",
            onClick = function() toggle.set(nil) end },
        action("Typed confirmation", "Open dialog", function()
            W.Modal({ title = "Typed confirmation", text = "This is a visual sample.",
                action = "Confirm", danger = true, typeToConfirm = "DEMO" })
        end),
    }, preview)

    demo("looks", "Skins, variants and schemes", {
        localControl("cards", "All available skins and every registered variant", "polestar", {
            choices = function() return skinChoices(theme) end, art = true, wide = true,
            help = "The real Polestar skin cards. Selection here is temporary.",
        }),
        localControl("cards", "Color schemes", "dusk", {
            choices = function()
                local choices = {}
                for _, scheme in ipairs(theme.SchemeChoices()) do
                    choices[#choices + 1] = { value = scheme.value, label = scheme.text or scheme.label,
                        draw = function(card) theme.DrawSchemeCard(card, scheme.value) end }
                end
                return choices
            end, art = true, wide = true,
        }),
        action("Font picker, text scale, motion, accents and appearance", "Open Theme", function()
            ps.UI.ShowOptions("theme")
        end, "Opens Polestar's actual font and color controls."),
        action("Guide layouts, including installed layout packs", "Open Theme", function()
            ps.UI.ShowOptions("theme")
        end, "Use the layout controls to see the original live preview."),
    })

    if theme.SkinSurfaces then
        local surface = theme.SkinSurfaces()
        demo("surfaces", "Skin API coverage", {
            action("Painter surfaces", "Show index", function()
                W.Modal({ title = "Polestar skin painters", text = table.concat(surface.paint, ", "), action = "Close" })
            end, "The runtime reports every painter supported by this Polestar build."),
            action("Skin and layout hooks", "Show index", function()
                W.Modal({ title = "Polestar skin hooks", text = table.concat(surface.hooks, ", "), action = "Close" })
            end, "Use the native preview links below to see the feature surfaces in context."),
        })
    end

    for _, page in ipairs(options.Pages()) do
        if page.key ~= "foreverpixels" then
            local controls = {}
            for _, tab in ipairs(page.tabs or {}) do
                local label = tab ~= "" and tab or page.name
                controls[#controls + 1] = action(label, "Open native preview", function()
                    ps.UI.ShowOptions(page.key)
                    options.Select(page.key, tab)
                end, page.name)
            end
            if #controls == 0 then
                controls[1] = action(page.name, "Open native page", function() ps.UI.ShowOptions(page.key) end)
            end
            demo("page." .. page.key, "Polestar / " .. page.name, controls)
        end
    end
    catalogRegistered = true
end

-- Names from the bundled Polestar/Media/UI directory. Polestar supplies the files.
mediaNames = {
    "band", "band-stars", "bolt", "bug", "check",
    "chevron-down", "chevron-left", "chevron-right", "chevron-up", "circle",
    "close", "compact", "cross", "dart", "dart-edge",
    "dart-gold", "disc-16", "disc-32", "disc-64", "discord",
    "emblem", "emblem-hot", "eye", "flag", "founder-emblem",
    "gamepad", "gear", "glow", "guides", "hourglass",
    "hourglass-sand", "house", "icon-accept", "icon-achieve", "icon-boat",
    "icon-bridge", "icon-buy", "icon-cave", "icon-collect", "icon-complete",
    "icon-craft", "icon-dungeon", "icon-elite", "icon-explore", "icon-fly",
    "icon-forever", "icon-gate", "icon-getfp", "icon-goto", "icon-group",
    "icon-hearth", "icon-interact", "icon-kill", "icon-learn", "icon-level",
    "icon-lift", "icon-mount", "icon-note", "icon-pass", "icon-rep",
    "icon-repair", "icon-sell", "icon-sethome", "icon-skill", "icon-talk",
    "icon-train", "icon-treasure", "icon-turnin", "icon-use", "icon-vendor",
    "info", "key", "knob-shadow", "layers", "link",
    "lock", "logo", "menu", "move", "pad-circle",
    "pad-cross", "pad-square", "pad-triangle", "palette", "plug",
    "plus", "qol-coin", "qol-fly-arrow", "qol-fly-ring", "qol-ring",
    "qol-target", "qol-toggles", "qol-upgrade", "record", "reload",
    "reset", "resize", "ring", "search", "shadow",
    "skin-check", "skin-ring", "skip", "sliders", "speaker",
    "star", "switch-edge-16", "switch-edge-32", "switch-edge-64", "switch-fill-16",
    "switch-fill-32", "switch-fill-64", "switch-focus-16", "switch-focus-32", "switch-focus-64",
    "veil-soft", "watermark", "white", "window", "wordmark",
    "wordmark-small",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Aurora\\Media\\curtain",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Aurora\\Media\\veil",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Hairline\\Media\\chip",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Hairline\\Media\\chip-rim",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Hairline\\Media\\dart",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Hairline\\Media\\dart-edge",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Hairline\\Media\\medallion",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Lanterns\\Media\\cap",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Lanterns\\Media\\cap-rim",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Lanterns\\Media\\corner",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Lanterns\\Media\\corner-rim",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Sheen\\Media\\glare",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Vellum\\Media\\paper",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Waymark\\Media\\compass",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Waymark\\Media\\dash",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Waymark\\Media\\medallion",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Waymark\\Media\\needle",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Waymark\\Media\\needle-edge",
    "Interface\\AddOns\\Polestar_Skins\\Skins\\Waymark\\Media\\paper",
}
