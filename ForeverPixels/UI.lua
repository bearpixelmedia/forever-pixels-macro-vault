local _, FP = ...
local launcher

function FP.Open(page)
    local ok, result, detail = pcall(FP.OpenPolestar, page)
    if ok and result then return end
    local reason = ok and (detail or "Enable Polestar Settings in WoW's AddOns list and reload.") or result
    FP.Report("ForeverPixels", "open Polestar settings", reason)
    print("Forever Pixels: " .. FP.errors[#FP.errors])
end

function FP.Toggle()
    if not FP.ClosePolestar() then FP.Open() end
end

function FP.SetLauncherVisible(visible)
    FP.options.hideLauncher = not visible
    if launcher then launcher:SetShown(visible) end
end

function FP.PaintLogo(widgets, icon, mode)
    icon:SetTexture((mode == "accent" or mode == "white") and FP.logoMask or FP.logo)
    if mode == "accent" then
        widgets.Color(icon, "accent")
    else
        widgets.Uncolor(icon)
        icon:SetVertexColor(1, 1, 1, 1)
    end
end

function FP.CreateLauncher()
    local ps = Polestar
    local maps = ps and ps.Maps
    if not (Minimap and maps and maps.MinimapButtonFace and ps.Widgets) then return end

    launcher = CreateFrame("Button", "ForeverPixelsMinimapButton", Minimap)
    launcher:SetPoint("RIGHT", Minimap, "RIGHT", -7, -32)
    launcher:SetFrameStrata("MEDIUM")
    launcher:SetFrameLevel(Minimap:GetFrameLevel() + 8)
    launcher:RegisterForClicks("LeftButtonUp")
    maps.MinimapButtonFace(launcher, "ForeverPixelsMinimapButtonIcon")
    local function brandIcon()
        FP.PaintLogo(ps.Widgets, launcher.Icon, ps.Get("maps.minimapButtonIcon"))
    end
    brandIcon()
    launcher:SetScript("OnClick", FP.Toggle)
    launcher:SetScript("OnEnter", function(self)
        ps.Widgets.Tooltip(self, "ANCHOR_LEFT", "Forever Pixels", { "Open Forever Pixels settings (/fp)." })
    end)
    launcher:SetScript("OnLeave", ps.Widgets.HideTooltip)
    launcher:SetShown(not FP.options.hideLauncher)

    if ps.On and maps.PaintMinimapButton then
        ps.On("SETTING_CHANGED", function(path)
            if path == nil or path == "" or path == "maps" or path == "maps.minimapButtonSize"
                or path == "maps.minimapButtonIcon" then
                maps.PaintMinimapButton(launcher)
                brandIcon()
            end
        end)
    end
end
