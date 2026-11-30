local addon, FP = ...
ForeverPixels = FP

FP.apiVersion = 1
local media = "Interface\\AddOns\\" .. addon .. "\\Media\\"
FP.logo, FP.logoMask = media .. "Logo", media .. "LogoMask"
FP.modules = {}
FP.errors = {}
FP.catalog = { ForeverPixels_Checklist = "Forever Pixels: Checklist" }

local addons = C_AddOns or {}
FP.version = addons.GetAddOnMetadata and addons.GetAddOnMetadata(addon, "Version") or "development"
local observers = CreateFrame("Frame")
local schema = 1
local sessionDB
local characterGUID
local characterName

local function tableOrEmpty(value)
    if type(value) == "table" then return value end
    return {}
end

function FP.Report(owner, operation, detail)
    if #FP.errors == 20 then table.remove(FP.errors, 1) end
    local ok, message = pcall(tostring, detail)
    FP.errors[#FP.errors + 1] = owner .. " / " .. operation .. ": " .. (ok and message or "Unprintable error")
end

local function initialize()
    sessionDB = tableOrEmpty(ForeverPixelsDB)
    if type(sessionDB.schema) == "number" and sessionDB.schema > schema then
        FP.Report(addon, "SavedVariables", "Newer schema detected. Changes are session-only.")
        sessionDB = {}
    else
        ForeverPixelsDB = sessionDB
    end
    if sessionDB.schema == nil or sessionDB.schema == 0 then
        -- Schema 0 used a flat account options table named settings.
        sessionDB.options = sessionDB.options or sessionDB.settings
        sessionDB.settings = nil
    end
    sessionDB.schema = schema
    sessionDB.options = tableOrEmpty(sessionDB.options)
    sessionDB.shared = tableOrEmpty(sessionDB.shared)
    sessionDB.characters = tableOrEmpty(sessionDB.characters)
    FP.options = sessionDB.options
end

function FP.Character()
    local guid = UnitGUID and UnitGUID("player")
    if issecretvalue and issecretvalue(guid) then return characterGUID end
    if type(guid) == "string" and guid ~= "" then characterGUID = guid end
    return characterGUID
end

function FP.ProfileMode()
    local id = FP.Character()
    local character = id and sessionDB.characters[id]
    return type(character) == "table" and character.personal == true and "Character" or "Account"
end

local function profile()
    if FP.ProfileMode() == "Account" then return sessionDB.shared end
    local character = sessionDB.characters[FP.Character()]
    character.modules = tableOrEmpty(character.modules)
    return character.modules
end

function FP.Invoke(record, operation, ...)
    local callback = record[operation]
    if not callback then return true end
    local ok, result = pcall(callback, ...)
    if not ok then
        record.failure = operation
        FP.Report(record.id, operation, result)
    end
    return ok, result
end

function FP.SetPersonal(enabled)
    local id = FP.Character()
    if not id then return false end
    local character = tableOrEmpty(sessionDB.characters[id])
    sessionDB.characters[id] = character
    character.personal = enabled == true
    for _, record in pairs(FP.modules) do
        FP.Invoke(record, "onChange", record.settings, nil)
    end
    return true
end

local function valid(option, value)
    if option.kind == "toggle" then return type(value) == "boolean" end
    if option.kind == "dropdown" then
        if type(option.choices) ~= "table" then return false end
        for _, choice in ipairs(option.choices) do
            if type(choice) == "table" and type(choice.value) == "string"
                and type(choice.text) == "string" and value == choice.value then return true end
        end
        return false
    end
    if option.kind == "text" then return type(value) == "string" and #value <= option.maxBytes end
    return false
end

local function moduleID(id)
    return type(id) == "string" and (id:match("^ForeverPixels_%w+$")
        or (addons.GetAddOnMetadata and addons.GetAddOnMetadata(id, "X-ForeverPixels-LegacyModule") == "1"))
end

function FP.RegisterModule(definition)
    local id = type(definition) == "table" and definition.id
    local function reject(reason)
        FP.Report(type(id) == "string" and id or addon, "registration", reason)
        return nil, reason
    end
    if not sessionDB then return reject("Core is still initializing") end
    if not moduleID(id) then return reject("Invalid module ID") end
    if FP.modules[id] then return reject("Duplicate module ID") end
    if definition.apiVersion ~= FP.apiVersion then return reject("Incompatible registration API") end
    if type(definition.title) ~= "string" or type(definition.version) ~= "string" then
        return reject("Module title and version are required")
    end
    if definition.options ~= nil and type(definition.options) ~= "table" then return reject("Invalid options") end
    if definition.onChange ~= nil and type(definition.onChange) ~= "function" then return reject("Invalid onChange") end
    if definition.describe ~= nil and type(definition.describe) ~= "function" then return reject("Invalid describe") end
    if definition.open ~= nil and type(definition.open) ~= "function" then return reject("Invalid open callback") end
    if definition.legacyAccount ~= nil and type(definition.legacyAccount) ~= "table" then
        return reject("Invalid Account migration")
    end
    local record = {
        open = definition.open,
        id = id, title = definition.title, version = definition.version, onChange = definition.onChange,
        describe = definition.describe, options = {}, keys = {},
    }
    for _, option in ipairs(definition.options or {}) do
        if type(option) ~= "table" or type(option.key) ~= "string" or option.key == "" or record.keys[option.key]
            or type(option.label) ~= "string" or (option.help ~= nil and type(option.help) ~= "string")
            or (option.kind == "text" and (type(option.maxBytes) ~= "number" or option.maxBytes < 1 or option.maxBytes > 240))
            or not valid(option, option.default) then
            return reject("Invalid option descriptor")
        end
        record.options[#record.options + 1] = option
        record.keys[option.key] = option
    end

    local settings = {}
    function settings:Get(key)
        local option = record.keys[key]
        if not option then return nil end
        local values = profile()[id]
        local value
        if type(values) == "table" then value = values[key] end
        if valid(option, value) then return value end
        return option.default
    end
    function settings:Set(key, value)
        local option = record.keys[key]
        if not option or not valid(option, value) then return false end
        local active = profile()
        active[id] = tableOrEmpty(active[id])
        active[id][key] = value
        FP.Invoke(record, "onChange", settings, key)
        return true
    end
    function settings:Reset()
        profile()[id] = nil
        FP.Invoke(record, "onChange", settings, nil)
    end
    if definition.legacyAccount then
        sessionDB.importedModules = tableOrEmpty(sessionDB.importedModules)
        if not sessionDB.importedModules[id] then
            local account = tableOrEmpty(sessionDB.shared[id])
            for key, value in pairs(definition.legacyAccount) do
                local option = record.keys[key]
                if option and account[key] == nil and valid(option, value) then account[key] = value end
            end
            sessionDB.shared[id] = account
            sessionDB.importedModules[id] = true
        end
    end
    record.settings = settings
    FP.modules[id] = record
    FP.Invoke(record, "onChange", settings, nil)
    return settings
end

function FP.Inventory()
    local entries = {}
    local name = UnitName and UnitName("player")
    if not (issecretvalue and issecretvalue(name)) and type(name) == "string" then
        characterName = name
    end
    local function include(id, title)
        if not entries[id] then entries[id] = { id = id, title = title } end
    end
    for id, title in pairs(FP.catalog) do include(id, title) end
    if addons.GetNumAddOns and addons.GetAddOnInfo then
        for index = 1, addons.GetNumAddOns() do
            local id, title = addons.GetAddOnInfo(index)
            if moduleID(id) then include(id, title or id) end
        end
    end
    for id, record in pairs(FP.modules) do include(id, record.title) end
    local list = {}
    for id, entry in pairs(entries) do
        local record = FP.modules[id]
        local exists = addons.DoesAddOnExist and addons.DoesAddOnExist(id)
        local loaded
        if exists and addons.IsAddOnLoaded then
            local _, fullyLoaded = addons.IsAddOnLoaded(id)
            loaded = fullyLoaded
        end
        entry.version = record and record.version
            or (exists and addons.GetAddOnMetadata and addons.GetAddOnMetadata(id, "Version"))
        if record then
            entry.title = record.title
            entry.status = record.failure and "Module error" or "Loaded"
        elseif not addons.DoesAddOnExist then
            entry.status = "Inventory unavailable"
        elseif not exists then
            entry.status = "Not installed"
        elseif loaded then
            entry.status = "Loaded without registration"
        elseif addons.GetAddOnEnableState and addons.GetAddOnEnableState(id, characterName) == 0 then
            entry.status = "Disabled in AddOns"
        elseif addons.DoesAddOnHaveLoadError and addons.DoesAddOnHaveLoadError(id) then
            entry.status = "Addon load error. See Diagnostics"
        elseif addons.GetAddOnMetadata and addons.GetAddOnMetadata(id, "X-ForeverPixels-API")
            and tonumber(addons.GetAddOnMetadata(id, "X-ForeverPixels-API")) ~= FP.apiVersion then
            entry.status = "Incompatible module API"
        elseif addons.IsAddOnLoadOnDemand and addons.IsAddOnLoadOnDemand(id) then
            local allowed, reason
            if addons.IsAddOnLoadable then
                allowed, reason = addons.IsAddOnLoadable(id, characterName, true)
            end
            if allowed == false then
                entry.status = "Blocked (" .. tostring(reason) .. ")"
            else
                entry.status = "Available on demand"
                entry.canLoad = addons.LoadAddOn ~= nil
            end
        else
            entry.status = "Unloaded. Check AddOns, then reload"
        end
        list[#list + 1] = entry
    end
    table.sort(list, function(a, b) return a.id < b.id end)
    return list
end

function FP.Load(entry)
    if not entry.canLoad or not addons.LoadAddOn then return false end
    if InCombatLockdown and InCombatLockdown() then
        FP.Report(entry.id, "load", "Try again after combat")
        return false
    end
    local ok, loaded, reason = pcall(addons.LoadAddOn, entry.id)
    if not ok or not loaded then
        FP.Report(entry.id, "load", ok and reason or loaded)
        return false
    end
    if not FP.modules[entry.id] then
        FP.Report(entry.id, "load", "Addon loaded without registering")
        return false
    end
    return true
end

function FP.Build()
    if not GetBuildInfo then return "Client build unavailable" end
    local version, build, _, interface = GetBuildInfo()
    return tostring(version) .. "." .. tostring(build) .. " (interface " .. tostring(interface) .. ")"
end

observers:RegisterEvent("ADDON_LOADED")
observers:RegisterEvent("PLAYER_LOGIN")
observers:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" then
        if name == addon then
            initialize()
            self:UnregisterEvent(event)
        end
    else
        self:UnregisterEvent(event)
        -- Eager modules can register before the player GUID is available.
        for _, record in pairs(FP.modules) do
            FP.Invoke(record, "onChange", record.settings, nil)
        end
        FP.CreateLauncher()
    end
end)

SLASH_FOREVERPIXELS1 = "/fp"
SlashCmdList.FOREVERPIXELS = function(input)
    local command = input:match("^%s*(.-)%s*$"):lower()
    if command == "version" then
        print("Forever Pixels " .. FP.version .. " | API " .. FP.apiVersion .. " | " .. FP.Build())
    elseif command == "help" then
        print("Forever Pixels: /fp, /fp settings, /fp profiles, /fp diagnostics, /fp demo, /fp version")
    elseif command == "" then
        FP.Toggle()
    else
        FP.Open(command)
    end
end
