local _, MV = ...

MV.MAKER_PRESS_LIMIT = 256

local function pressIcon(mv, step, maker)
	if step.icon then return step.icon end
	if step.kind == "spell" then
		local texture = C_Spell and C_Spell.GetSpellTexture or GetSpellTexture
		if texture then return texture(tonumber(step.value) or step.value) or maker.icon end
	elseif step.kind == "item" then
		local _, icon = mv:MakerItemDetails(step.value)
		return icon or maker.icon
	elseif step.kind == "macro" then
		local macro = mv:MakerFindMacro(step.value, step.scope)
		return macro and macro.icon or maker.icon
	end
	return maker.icon
end

-- Every entry in the plan is exactly one player input. The plan is built
-- outside combat, and a pause is represented by the absence of an action.
function MV:CompileMakerPresses(maker)
	local entries, problems = {}, {}
	local actionCount = 0
	for index, step in ipairs(maker.steps) do
		if step.kind == "pause" then
			local count = self:MakerPauseCount(step.value)
			if count then
				entries[index] = { source = index, label = "Pause", icon = step.icon or 136106, count = count }
			else
				problems[#problems + 1] = ("step %d: a pause takes 1 to 12 presses"):format(index)
			end
		else
			local lines, why = self:MakerStepLines(step)
			local body = lines and table.concat(lines, "\n")
			if not body or body == "" or #body > self.MAX_BODY then
				why = why or (body == "" and "has no commands" or
					("uses %d bytes in one press (maximum %d)"):format(#body, self.MAX_BODY))
				problems[#problems + 1] = ("step %d: %s"):format(index, why)
			else
				entries[index] = { body = body, source = index, icon = pressIcon(self, step, maker),
					label = self:MakerStepLabel(step), count = 1 }
				actionCount = actionCount + 1
			end
		end
	end
	if #problems > 0 or #maker.steps == 0 then return {}, problems end
	if actionCount == 0 then return {}, { "Add an action to the sequence before arming it." } end

	local options = self:ReadMakerGSEOptions(maker.gse)
	local plan, total = {}, 0
	local ordered = options.order ~= "Sequential"
	for index, entry in ipairs(entries) do
		total = total + entry.count * (ordered and (#entries - index + 1) or 1)
	end
	total = total * options.copies + options.pause
	if total > self.MAKER_PRESS_LIMIT then
		return {}, { ("This cycle has %d presses (maximum %d). Reduce steps or loop copies."):format(
			total, self.MAKER_PRESS_LIMIT) }
	end
	local function add(index)
		local entry = entries[index]
		for _ = 1, entry.count do plan[#plan + 1] = entry end
	end
	for _ = 1, options.copies do
		if ordered then
			for last = 1, #entries do
				if options.order == "Priority" then
					for index = 1, last do add(index) end
				else
					for index = last, 1, -1 do add(index) end
				end
			end
		else
			for index in ipairs(entries) do add(index) end
		end
	end
	for _ = 1, options.pause do plan[#plan + 1] = { label = "Pause", icon = 136106 } end
	return plan, problems
end

function MV:PreviewMakerPresses(maker, selected)
	local plan, problems = self:CompileMakerPresses(maker)
	local parts, length, first, last = {}, 0
	for index, entry in ipairs(plan) do
		local title = ("# Press %d: %s"):format(index, entry.label)
		local block = title .. (entry.body and ("\n" .. entry.body) or "")
		local offset = #parts == 0 and 0 or 2
		if selected and entry.source == selected and not first then
			first = length + offset + 1
			last = length + offset + #block
		end
		length = length + offset + #block
		parts[#parts + 1] = block
	end
	return table.concat(parts, "\n\n"), problems, first, last, #plan
end

-- The protected button handles the hardware click. Its restricted handler only
-- selects attributes for that click. It never calls a spell or repeats an input.
local onPress = [[
	if button ~= "LeftButton" or down then return end
	local count = self:GetAttribute("mvp-count") or 0
	if count == 0 then return end
	local index = self:GetAttribute("mvp-next") or 1
	local body = self:GetAttribute("mvp-body-" .. index)
	self:SetAttribute("macrotext", body)
	self:SetAttribute("type", body and "macro" or nil)
	self:SetAttribute("mvp-next", index == count and 1 or index + 1)
]]

function MV:CreateMakerPressButton(parent)
	if InCombatLockdown and InCombatLockdown() then return nil, "Leave combat to create the sequence button." end
	local frame = CreateFrame("Button", "MacroVaultProPressButton", parent,
		"SecureActionButtonTemplate,SecureHandlerBaseTemplate")
	frame:RegisterForClicks("LeftButtonUp")
	frame:SetAttribute("useOnKeyDown", false)
	frame:WrapScript(frame, "OnClick", onPress)
	return frame
end

function MV:ArmMakerPressButton(frame, plan)
	if InCombatLockdown and InCombatLockdown() then return false, "Leave combat to change the armed sequence." end
	for index = 1, math.max(frame:GetAttribute("mvp-count") or 0, #plan) do
		frame:SetAttribute("mvp-body-" .. index, plan[index] and plan[index].body)
	end
	frame:SetAttribute("macrotext", nil)
	frame:SetAttribute("type", nil)
	frame:SetAttribute("mvp-next", 1)
	frame:SetAttribute("mvp-count", #plan)
	return true
end

local nativeBars = {
	{ "ActionButton", "Main bar", "ACTIONBUTTON" },
	{ "MultiBarBottomLeftButton", "Bottom left", "MULTIACTIONBAR1BUTTON" },
	{ "MultiBarBottomRightButton", "Bottom right", "MULTIACTIONBAR2BUTTON" },
	{ "MultiBarRightButton", "Right bar", "MULTIACTIONBAR3BUTTON" },
	{ "MultiBarLeftButton", "Left bar", "MULTIACTIONBAR4BUTTON" },
	{ "MultiBar5Button", "Bar 5", "MULTIACTIONBAR5BUTTON" },
	{ "MultiBar6Button", "Bar 6", "MULTIACTIONBAR6BUTTON" },
	{ "MultiBar7Button", "Bar 7", "MULTIACTIONBAR7BUTTON" },
}

local PRESS_BAR_KEY = "CLICK MacroVaultProBarKey:LeftButton"
_G.BINDING_HEADER_MACROVAULTPRO = "MacroVaultPro"
_G["BINDING_NAME_" .. PRESS_BAR_KEY] = "Activate linked Maker sequence"

function MV:MakerNativeBarTarget(button)
	local name = button and button.GetName and button:GetName()
	if not name or not button.GetAttribute or not button.GetID
		or not button.IsProtected or not button:IsProtected()
		or (button.IsForbidden and button:IsForbidden()) then return end
	local number, label, command, main
	for _, bar in ipairs(nativeBars) do
		number = tonumber(name:match("^" .. bar[1] .. "(%d+)$"))
		if number and number >= 1 and number <= 12 then
			label, command, main = bar[2] .. " " .. number, bar[3] .. number, bar[1] == "ActionButton"
			break
		end
	end
	if not label and name:match("^Gamepad[%w_]+ActionButton%d+$") then
		local group, padSlot = name:match("(%u%l+Bar)ActionButton(%d+)$")
		padSlot = padSlot or name:match("ActionButton(%d+)$")
		label = "Gamepad " .. (group and group .. " " or "") .. padSlot
	end
	if not label then return end
	local slot = tonumber(button:GetAttribute("action")) or tonumber(button.action)
	if not slot or slot < 1 then
		local id, page = button:GetID(), tonumber(button:GetAttribute("actionpage"))
		if not id or id < 1 or (not page and not main) then return end
		slot = id + ((page or 1) - 1) * 12
	end
	if main and slot > 72 then return end
	return { button = button, name = name, slot = slot, label = label, command = command, main = main }
end

function MV:ListMakerNativeBarTargets()
	local items = {}
	if not GetActionInfo then return items end
	for _, bar in ipairs(nativeBars) do
		for index = 1, 12 do
			local button = _G[bar[1] .. index]
			local target = button and button.IsVisible and button:IsVisible() and self:MakerNativeBarTarget(button)
			if target and not GetActionInfo(target.slot) and not button:GetAttribute("gse-button")
				and (button:GetAttribute("type") == "action") then
				target.key = target.name
				items[#items + 1] = target
			end
		end
	end
	return items
end

-- Both input routes honor the page, slot contents and special action bars.
local checkMakerBarSlot = [[
	if not bar then return end
	local placed = bar:GetAttribute("mvpsequence-slot")
	if not placed or not GetActionInfo then return end
	if HasVehicleActionBar and HasVehicleActionBar() then return end
	if HasOverrideActionBar and HasOverrideActionBar() then return end
	if HasPossessBar and HasPossessBar() then return end
	if bar:GetAttribute("mvpsequence-main") and GetBonusBarOffset and GetBonusBarOffset() > 0 then return end
	local id = bar:GetID()
	local page = id > 0 and bar:GetEffectiveAttribute("actionpage")
	local slot = page and (id + (page - 1) * 12) or bar:GetEffectiveAttribute("action")
	if slot ~= placed or GetActionInfo(slot) then return end
]]
local routeMakerPress = [[
	if button ~= "LeftButton" or self:GetAttribute("type") ~= "action" then return end
	local bar = self
]] .. checkMakerBarSlot .. [[
	self:SetAttribute("type", "click")
	return nil, true
]]
local restoreMakerBarType = [[
	if self:GetAttribute("type") == "click" then self:SetAttribute("type", "action") end
]]
local routeMakerBarKey = [[
	self:SetAttribute("type", nil)
	local bar = self:GetFrameRef("bar")
]] .. checkMakerBarSlot .. [[
	self:SetAttribute("type", "click")
]]

local function clearMakerBarRoute(control, button, executor)
	if not (control.makerWrapped and control.makerWrapped[button]) then return end
	control:SetFrameRef("bar", button)
	control:Execute([[
		local bar = self:GetFrameRef("bar")
		bar:SetAttribute("mvpsequence-slot", nil)
		bar:SetAttribute("mvpsequence-main", nil)
	]])
	if button:GetAttribute("clickbutton") == executor then button:SetAttribute("clickbutton", nil) end
end

function MV:PlaceMakerPressOnBar(control, target, executor)
	if InCombatLockdown and InCombatLockdown() then return false, "Leave combat to place a sequence." end
	local current = self:MakerNativeBarTarget(target.button)
	if not current or current.slot ~= target.slot or not GetActionInfo or GetActionInfo(target.slot)
		or target.button:GetAttribute("gse-button") or target.button:GetAttribute("clickbutton")
		or target.button:GetAttribute("type") ~= "action" then
		return false, "Choose an empty, unclaimed slot on a native action bar."
	end
	local button = target.button
	control.makerWrapped = control.makerWrapped or {}
	local ok = pcall(function()
		control:SetFrameRef("bar", button)
		if not control.makerWrapped[button] then
			control:WrapScript(button, "OnClick", routeMakerPress, restoreMakerBarType)
			control.makerWrapped[button] = true
		end
		button:SetAttribute("clickbutton", executor)
		control:Execute(([[
			local bar = self:GetFrameRef("bar")
			bar:SetAttribute("mvpsequence-main", %s)
			bar:SetAttribute("mvpsequence-slot", %d)
		]]):format(target.main and "true" or "nil", target.slot))
	end)
	if not ok then
		pcall(clearMakerBarRoute, control, button, executor)
		return false, "This client refused the native action-bar connection."
	end
	return true
end

function MV:RemoveMakerPressFromBar(control, target, executor)
	if InCombatLockdown and InCombatLockdown() then return false, "Leave combat to release the action-bar slot." end
	if target then
		local ok = pcall(clearMakerBarRoute, control, target.button, executor)
		if not ok then
			return false, "WoW did not release the sequence slot. Reload the UI to reset it."
		end
	end
	return self:ClearMakerPressBarKey(control)
end

function MV:BindMakerPressBarKey(control, target, key)
	if InCombatLockdown and InCombatLockdown() then return false, "Leave combat to change the sequence key." end
	if not (target and control and GetBindingAction
		and SetOverrideBinding and ClearOverrideBindings) then
		return false, "Place the sequence on a native action bar before assigning a key."
	end
	if type(key) ~= "string" or key == "" then return false, "Choose a key or chord." end
	local executor = target.button:GetAttribute("clickbutton")
	if not executor or target.button:GetAttribute("mvpsequence-slot") ~= target.slot then
		return false, "The native slot is no longer linked."
	end
	local saved, active = GetBindingAction(key), GetBindingAction(key, true)
	if (saved and saved ~= "" and saved ~= PRESS_BAR_KEY)
		or (active and active ~= "" and active ~= PRESS_BAR_KEY) then
		return false, "That key already belongs to a different action."
	end
	local prepared = pcall(function()
		local relay = control.makerBarKey
		if not relay then
			relay = CreateFrame("Button", "MacroVaultProBarKey", UIParent,
				"SecureActionButtonTemplate,SecureHandlerBaseTemplate")
			relay:SetSize(1, 1)
			relay:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT")
			relay:EnableMouse(false)
			relay:RegisterForClicks("LeftButtonUp")
			relay:SetAttribute("useOnKeyDown", false)
			relay:WrapScript(relay, "OnClick", routeMakerBarKey)
			control.makerBarKey = relay
		end
		relay:SetFrameRef("bar", target.button)
		relay:SetAttribute("clickbutton", executor)
	end)
	if not prepared then return false, "WoW refused the sequence's key button." end
	local prior = control.makerKey
	ClearOverrideBindings(control)
	local ok = saved == PRESS_BAR_KEY or pcall(SetOverrideBinding, control, false, key, PRESS_BAR_KEY)
	if not ok or GetBindingAction(key, true) ~= PRESS_BAR_KEY then
		ClearOverrideBindings(control)
		if prior then pcall(SetOverrideBinding, control, false, prior, PRESS_BAR_KEY)
		else control.makerBarKey:SetAttribute("clickbutton", nil) end
		return false, "WoW did not accept that key."
	end
	control.makerKey = key
	return true
end

function MV:ClearMakerPressBarKey(control)
	if InCombatLockdown and InCombatLockdown() then return false, "Leave combat to clear the sequence key." end
	if not control then return true end
	if ClearOverrideBindings then ClearOverrideBindings(control) end
	if control.makerBarKey then control.makerBarKey:SetAttribute("clickbutton", nil) end
	control.makerKey = nil
	return true
end
