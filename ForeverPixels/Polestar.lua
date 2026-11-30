local _, FP = ...
local pageKey = "foreverpixels"
local registered = {}

local function selectTab(ps, tab)
    ps.UI.ShowOptions(pageKey)
    ps.UI.Options.Select(pageKey, tab)
end

local function register(ps, key, tab, section, controls, preview)
    if registered[key] then return end
    local ok, why = ps.RegisterOptions({
        page = "Forever Pixels", key = pageKey, icon = FP.logoMask, group = "setup", order = 70,
        tab = tab, section = section, controls = controls, preview = preview,
    })
    if not ok then error(why) end
    registered[key] = true
end

local function action(label, button, callback, help)
    return { kind = "button", label = label, button = button, onClick = callback, help = help }
end

local function textPreview(ps, record)
    local options = {}
    for _, option in ipairs(record.options) do
        if option.kind == "text" then options[#options + 1] = option end
    end
    return function(host)
        local widgets = ps.Widgets
        local panel = CreateFrame("Frame", nil, host)
        record.polestarPreview = panel
        local summary = widgets.Text(panel, "label", "text")
        summary:SetPoint("TOPLEFT", 10, -8)
        local fields = {}
        for index, option in ipairs(options) do
            local edit = widgets.SearchBox(panel, option.label)
            edit:SetMaxBytes(option.maxBytes)
            local label = widgets.Text(panel, "label", "text")
            label:SetText(option.label)
            label:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, -33 - (index - 1) * 58)
            edit:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -4)
            local function save()
                record.settings:Set(option.key, edit:GetText())
                edit:ClearFocus()
                panel:Layout(panel:GetWidth())
            end
            local button = widgets.Button(panel, "Save", save, { width = 70 })
            button:SetPoint("LEFT", edit, "RIGHT", 8, 0)
            edit:SetScript("OnEnterPressed", save)
            edit:SetScript("OnEscapePressed", function()
                edit:SetText(record.settings:Get(option.key))
                edit:ClearFocus()
            end)
            fields[index] = edit
        end
        function panel:Layout(width)
            self:SetWidth(width)
            self:SetHeight(32 + #fields * 58)
            local ok, result = FP.Invoke(record, "describe", record.settings)
            summary:SetWidth(math.max(1, width - 20))
            summary:SetText(ok and type(result) == "string" and result:gsub("|", "||") or "")
            for index, edit in ipairs(fields) do
                edit:SetWidth(math.max(80, math.min(400, width - 108)))
                if not edit:HasFocus() then edit:SetText(record.settings:Get(options[index].key)) end
            end
            return self:GetHeight()
        end
        return panel
    end
end

local function moduleTab(ps, record)
    local controls = {}
    if record.open then
        controls[#controls + 1] = action("Macro workspace", "Open workspace", function()
            local ok, opened = FP.Invoke(record, "open")
            if ok and opened then FP.ClosePolestar() end
        end)
    end
    for _, option in ipairs(record.options) do
        if option.kind == "toggle" or option.kind == "dropdown" then
            controls[#controls + 1] = {
                kind = option.kind, label = option.label, help = option.help, choices = option.choices,
                get = function() return record.settings:Get(option.key) end,
                set = function(value)
                    if value == nil then value = option.default end
                    record.settings:Set(option.key, value)
                    local panel = record.polestarPreview
                    if panel and panel:IsShown() then panel:Layout(panel:GetWidth()) end
                end,
            }
        end
    end
    local reset = action("Restore module defaults", "Reset", function()
        record.settings:Reset()
        selectTab(ps, record.title)
    end)
    reset.confirm = true
    reset.confirmText = function() return "Reset this module in the " .. FP.ProfileMode() .. " profile?" end
    controls[#controls + 1] = reset
    register(ps, record.id .. ".settings", record.title, "Module settings", controls, textPreview(ps, record))
end

local function inventoryStatus(id)
    for _, entry in ipairs(FP.Inventory()) do
        if entry.id == id then
            local record = FP.modules[id]
            if record then
                local ok, result = FP.Invoke(record, "describe", record.settings)
                if ok and type(result) == "string" then
                    return entry.status .. " | " .. result:gsub("|", "||")
                end
            end
            return entry.status
        end
    end
    return "Unavailable"
end

local function addPages(ps)
    register(ps, "dashboard", "Dashboard", "Addon management", {
        action("Enable or disable addons in WoW's AddOns list, then reload.", "Display settings", function()
            selectTab(ps, "Settings")
        end),
    })
    register(ps, "settings", "Settings", "Forever Pixels preferences", {
        { kind = "toggle", label = "Show the Forever Pixels minimap launcher",
            get = function() return not FP.options.hideLauncher end,
            set = function(value) FP.SetLauncherVisible(value ~= false) end },
        action("Appearance is shared with Polestar.", "Theme settings", function()
            ps.UI.ShowOptions("theme")
        end, "Use Polestar's theme, font, scale, and motion settings for this window."),
    })
    register(ps, "profiles", "Profiles", "Checklist and module settings", {
        { kind = "dropdown", label = "Active Forever Pixels profile",
            choices = { { value = "Account", text = "Account" }, { value = "Character", text = "Character" } },
            get = FP.ProfileMode, set = function(value) FP.SetPersonal(value == "Character") end,
            disabled = function() return not FP.Character() end,
            help = "Account shares module settings. Character stores separate settings for this character." },
    })
    register(ps, "diagnostics", "Diagnostics", "Runtime information", {
        action(function() return "Forever Pixels " .. FP.version .. " | API " .. FP.apiVersion end,
            "Print report", function()
                print("Forever Pixels " .. FP.version .. " | " .. FP.Build() .. " | " .. tostring(_VERSION))
                for _, entry in ipairs(FP.Inventory()) do
                    print(entry.title .. " " .. (entry.version or "") .. ": " .. entry.status)
                end
                for _, report in ipairs(FP.errors) do print(report) end
            end, FP.Build()),
    })
    for _, entry in ipairs(FP.Inventory()) do
        local id = entry.id
        local row = action(function() return entry.title:gsub("^Forever Pixels: ", "") .. " | " .. inventoryStatus(id) end, "Open", function()
            for _, current in ipairs(FP.Inventory()) do
                if current.id == id and current.canLoad then FP.Load(current) end
            end
            local record = FP.modules[id]
            if record then
                moduleTab(ps, record)
                selectTab(ps, record.title)
            else
                selectTab(ps, "Diagnostics")
            end
        end)
        row.disabled = function()
            if FP.modules[id] then return false end
            for _, current in ipairs(FP.Inventory()) do
                if current.id == id then return not current.canLoad end
            end
            return true
        end
        register(ps, id .. ".dashboard", "Dashboard", "Forever Pixels modules", { row })
        if FP.modules[id] then moduleTab(ps, FP.modules[id]) end
    end
end

function FP.OpenPolestar(view)
    local ps = Polestar
    if not (ps and ps.RegisterOptions and ps.UI and ps.UI.LoadOptions) then return false end
    if InCombatLockdown and InCombatLockdown() then return false, "Open settings after combat." end
    if not ps.UI.LoadOptions() or not ps.UI.Options or not ps.UI.Options.Select then return false end
    addPages(ps)
    if FP.RegisterDesignDemo then FP.RegisterDesignDemo(ps, register) end
    local tabs = { settings = "Settings", profiles = "Profiles", diagnostics = "Diagnostics", demo = "Demo" }
    local record = FP.modules[view]
    selectTab(ps, record and record.title or tabs[view] or "Dashboard")
    return true
end

function FP.ClosePolestar()
    local options = Polestar and Polestar.UI and Polestar.UI.Options
    local frame = options and options.frame
    if frame and frame:IsShown() and options.page and options.page.key == pageKey then
        frame:Hide()
        return true
    end
end
