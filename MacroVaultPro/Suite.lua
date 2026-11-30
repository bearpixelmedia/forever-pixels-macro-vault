local addon, MV = ...
local FP = ForeverPixels
local title = "Forever Pixels: Macro Vault Pro"
local options = {
    { key = "welcomeHidden", kind = "toggle", label = "Skip Welcome at login", default = false },
    { key = "hideGuide", kind = "toggle", label = "Hide tab guidance", default = true },
    { key = "perCharacter", kind = "toggle", label = "Prefer character macro slots", default = false },
    { key = "sortBySlot", kind = "toggle", label = "Sort My Macros by slot", default = false },
    { key = "macroFilter", kind = "dropdown", label = "My Macros scope", default = "all",
        choices = { { value = "all", text = "All macros" }, { value = "account", text = "Account-wide" },
            { value = "char", text = "Character only" } } },
    { key = "feedbackSound", kind = "toggle", label = "Play action sounds", default = false },
    { key = "feedbackRumble", kind = "toggle", label = "Pulse the gamepad on actions", default = false },
    { key = "feedbackReduceMotion", kind = "toggle", label = "Suppress action flashes", default = false },
}

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, loaded)
    if loaded ~= addon then return end
    self:UnregisterEvent("ADDON_LOADED")
    local legacy = {}
    for _, option in ipairs(options) do legacy[option.key] = MacroVaultProDB[option.key] end
    legacy.sortBySlot = MacroVaultProDB.macroSort == "slot"

    Polestar.Theme.OnChanged(function()
        if MV.UI.frame and MV.UI.frame:IsShown() then MV.UI:FitWindow() end
    end, true)
    Polestar.On("SETTING_CHANGED", function(path)
        if path == "ui.scale" and MV.UI.frame and MV.UI.frame:IsShown() then MV.UI:FitWindow() end
    end)
    MV.preferences = FP.RegisterModule({
        id = addon,
        title = title,
        version = MV.VERSION,
        apiVersion = 1,
        options = options,
        legacyAccount = legacy,
        describe = function() return "Macro workbench" end,
        open = function()
            MV.UI:Show()
            return MV.UI.frame and MV.UI.frame:IsShown()
        end,
        onChange = function(values, key)
            if not MV.preferences then return end
            if not key or key == "perCharacter" then
                local scope = values:Get("perCharacter") and "char" or "account"
                MV.UI.libraryScope = scope
                if not MV.UI.editorIndex then
                    MV.UI.editorScope = scope
                    MV.UI:UpdateEditorScope()
                end
            end
            if not values:Get("feedbackSound") then MV.UI:StopFeedbackSound() end
            if not values:Get("feedbackRumble") then MV.UI:StopFeedbackRumble() end
            if MV.UI.frame and MV.UI.frame:IsShown() then
                if not key or key == "hideGuide" then MV.UI:UpdateGuide() end
                MV.UI:RefreshProfileControls()
                MV.UI:Refresh()
            end
        end,
    })
end)
