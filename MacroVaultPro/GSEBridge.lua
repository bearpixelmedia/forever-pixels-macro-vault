local _, MV = ...
MV = MV or _G.MacroVaultPro

local SHARE_PREFIX = "!GSE3!"
local GSE_FORMAT_VERSION = 3340
MV.GSE_SHARE_LIMIT = 64000

local function wholeNumber(value, minimum, maximum)
	local amount = tonumber(value)
	if amount and amount >= minimum and amount <= maximum and amount == math.floor(amount) then return amount end
end

local function codec()
	local api = C_EncodingUtil
	if not api or not api.DecodeBase64 or not api.DecompressString or not api.DeserializeCBOR
		or not api.EncodeBase64 or not api.CompressString or not api.SerializeCBOR then
		return nil, "This client does not provide the GSE share codec."
	end
	return api
end

local function appendVersions(items, name, sequence)
	if type(sequence) ~= "table" or type(sequence.Versions) ~= "table" then return end
	local meta = type(sequence.MetaData) == "table" and sequence.MetaData or {}
	if type(name) ~= "string" or name == "" then name = meta.Name end
	if type(name) ~= "string" or name == "" then return end
	name = name:gsub("%c", " "):sub(1, 120)
	for number, version in pairs(sequence.Versions) do
		if type(version) == "table" and wholeNumber(number, 1, 1000) then
			if #items >= 120 then return false end
			local index = tonumber(number)
			items[#items + 1] = {
				key = #items + 1, name = name, version = index, active = tonumber(meta.Default or 1) == index,
				actions = version.Actions, protected = meta.noExport == true,
				combatReset = type(version.InbuiltVariables) == "table" and version.InbuiltVariables.Combat == true,
				platformID = type(meta.PlatformID) == "string" and meta.PlatformID or nil,
			}
		end
	end
end

local function indexEmbeds(items)
	local sources = { names = {}, ids = {} }
	local function add(index, key, item)
		index[key] = index[key] == nil and item or false
	end
	for _, item in ipairs(items) do
		if item.active then
			add(sources.names, item.name:lower(), item)
			if item.platformID and item.platformID ~= "" then add(sources.ids, item.platformID, item) end
		end
	end
	for _, item in ipairs(items) do item.embedSources = sources end
end

function MV:ReadGSEShare(text)
	if type(text) ~= "string" or text == "" then return nil, "Paste a GSE 3 sequence or collection export." end
	if #text > self.GSE_SHARE_LIMIT then return nil, "That GSE share is too large." end
	if text:find(SHARE_PREFIX .. "+", 1, true) then return nil, "Open this protected collection in GSE." end
	local encoded = text:match("!GSE3!([%w+/=_%-]+)")
	if not encoded then return nil, "Paste a GSE 3 sequence or collection export." end
	local api, reason = codec()
	if not api then return nil, reason end
	local decoded = nil
	local ok = pcall(function()
		local compressed = api.DecodeBase64(encoded)
		if type(compressed) ~= "string" then return end
		local data = api.DecompressString(compressed)
		if type(data) == "string" and #data <= 1024 * 1024 then decoded = api.DeserializeCBOR(data) end
	end)
	if not ok or type(decoded) ~= "table" then return nil, "WoW could not decode this GSE share." end

	local items = {}
	if decoded.type == "COLLECTION" then
		local payload = decoded.payload
		if type(payload) == "table" and type(payload.Sequences) == "table" then
			for name, sequence in pairs(payload.Sequences) do
				if appendVersions(items, name, sequence) == false then return nil, "Share a collection with at most 120 versions." end
			end
		end
	else
		if appendVersions(items, decoded[1], decoded[2] or decoded) == false then
			return nil, "Share a sequence with at most 120 versions."
		end
	end
	if #items == 0 then return nil, "This share has no GSE sequence versions." end
	indexEmbeds(items)
	table.sort(items, function(a, b)
		if a.name:lower() ~= b.name:lower() then return a.name:lower() < b.name:lower() end
		return a.version < b.version
	end)
	return items
end

local function actionValue(value)
	if type(value) ~= "number" and type(value) ~= "string" then return nil end
	value = MV.trim(tostring(value))
	if value ~= "" and value:sub(1, 1) ~= "=" and not value:find("%c") then return value end
end

local function convertAction(block)
	local kind = block.type
	if not kind then
		kind = block.spell and "spell" or block.item and "item" or block.toy and "toy"
			or block.action and "pet" or "macro"
	end
	if kind == "macro" then
		local raw = block.macrotext or block.macro
		if type(raw) ~= "string" or MV.trim(raw):sub(1, 1) == "=" then
			return nil, "Macro expressions need GSE."
		end
		local body = MV:MakerActionText(raw)
		if body then return { kind = "action", value = body } end
		local name = actionValue(raw)
		if name and not name:find("[#/]") and #name <= MV.MAX_NAME then
			return { kind = "macro", value = name }
		end
		return nil, "Check this block in GSE. It has no usable slash-command text."
	end

	local value = actionValue(kind == "pet" and block.action or block[kind])
	if not value then return nil, "Dynamic action values need GSE." end
	local target = block.unit
	if target == "" or target == "target" then target = nil end
	if target and (type(target) ~= "string" or not target:match("^[%a][%w]*$")) then
		return nil, "Dynamic units need GSE."
	end
	local hasRanks = type(block.Ranks) == "table" and next(block.Ranks) ~= nil
	if kind == "spell" and not hasRanks and (not target or MV.MAKER_TARGET_SET[target]) then
		return { kind = "spell", value = value, target = target }
	end
	-- Pet slots and ranked-spell behavior have no faithful generic macro-text translation.
	if kind == "pet" then return nil, "Pet ability slots need GSE. Add pet commands manually in Maker." end
	if kind == "spell" and hasRanks then return nil, "Spell rank mappings need GSE." end
	local itemID = value:match("^item:([1-9]%d*)$") or value:match("^([1-9]%d*)$")
	if kind == "item" and itemID and (value:sub(1, 5) == "item:" or tonumber(itemID) > 19)
		and (not target or MV.MAKER_TARGET_SET[target]) then
		return MV:ReadMakerShareStep("i:item%3A" .. itemID .. (target and "@" .. target or ""), 1)
	end
	if kind ~= "spell" and kind ~= "item" and kind ~= "toy" then return nil, "Unsupported GSE action: " .. tostring(kind) end
	if kind == "toy" and itemID then value = "item:" .. itemID end
	if kind == "item" and itemID and tonumber(itemID) > 19 then value = "item:" .. itemID end
	local command = kind == "spell" and "/cast " or "/use "
	local body, why = MV:MakerActionText(command .. (target and "[@" .. target .. "] " or "") .. value)
	if not body then return nil, why end
	return { kind = "action", value = body }
end

local function flattenBlocks(blocks, steps, depth, path, sources, linking, loopOrder, copies)
	if type(blocks) ~= "table" or depth > 8 then return false, "This GSE tree is too deeply nested or has no actions." end
	local groups = {}
	local count = 0
	for key in pairs(blocks) do
		if type(key) == "number" then
			if key < 1 or key > 500 or key ~= math.floor(key) then return false, "The GSE blocks are not an ordered list." end
			count = count + 1
		end
	end
	for index = 1, count do
		local block = blocks[index]
		local at = path == "" and tostring(index) or path .. "." .. index
		if type(block) ~= "table" then return false, "Block " .. at .. " is missing or has an older format." end
		if not block.Disabled then
			local child = {}
			if block.Type == "Loop" then
				local order = block.StepFunction or "Sequential"
				if MV:ReadMakerGSEOptions({ order = order }).order ~= order then
					return false, "Block " .. at .. " uses a GSE-specific loop order."
				end
				local repeats = wholeNumber(block.Repeat or 1, 1, 20)
				if not repeats then return false, "Block " .. at .. " exceeds Maker’s loop preview limit." end
				local ok, message = flattenBlocks(block, child, depth + 1, at, sources, linking, order, repeats)
				if not ok then return false, message end
			elseif block.Type == "If" then
				local expression = type(block.Variable) == "string" and MV.trim(block.Variable:gsub("^%s*=", ""))
				if expression ~= "true" and expression ~= "false" then
					return false, ("Block %s uses If with a dynamic variable. Keep this version in GSE."):format(at)
				end
				local branch = block[expression == "true" and 1 or 2]
				if branch then
					local ok, reason = flattenBlocks(branch, child, depth + 1, at, sources, linking)
					if not ok then return false, reason end
				end
			elseif block.Type == "Embed" then
				local embedded
				if sources then
					if type(block.SequenceID) == "string" then embedded = sources.ids[block.SequenceID] end
					if embedded == nil and type(block.Sequence) == "string" then
						embedded = sources.names[block.Sequence:lower()]
					end
				end
				if not embedded then
					return false, ("Block %s needs a unique default version of its embedded sequence in this collection."):format(at)
				end
				if embedded.protected then return false, ("Block %s embeds a protected sequence."):format(at) end
				if linking[embedded] then return false, ("Block %s contains a circular sequence embed."):format(at) end
				linking[embedded] = true
				local ok, reason = flattenBlocks(embedded.actions, child, depth + 1, at, sources, linking)
				linking[embedded] = nil
				if not ok then return false, reason end
			elseif block.Type == "Pause" and not block.MS then
				local clicks = wholeNumber(block.Clicks, 2, 12)
				if not clicks then return false, ("Block %s needs a pause of 2 to 12 presses."):format(at) end
				child[1] = { kind = "pause", value = tostring(clicks), icon = 136106 }
			elseif block.Type == "Action" or block.Type == nil then
				local step, reason = convertAction(block)
				if not step then return false, ("Block %s. %s"):format(at, reason) end
				child[1] = step
			else
				return false, ("Block %s uses %s. Keep this version in GSE."):format(at, tostring(block.Type))
			end
			if #child > 0 then groups[#groups + 1] = child end
		end
	end
	local function add(index)
		for _, step in ipairs(groups[index]) do
			if #steps >= MV.MAKER_MAX_STEPS then return false end
			local copy = {}
			for key, value in pairs(step) do copy[key] = value end
			steps[#steps + 1] = copy
		end
		return true
	end
	local limit = "The expanded sequence exceeds Maker’s 12-step limit."
	for _ = 1, copies or 1 do
		for last = 1, #groups do
			if loopOrder == "Priority" then
				for index = 1, last do if not add(index) then return false, limit end end
			elseif loopOrder == "ReversePriority" then
				for index = last, 1, -1 do if not add(index) then return false, limit end end
			elseif not add(last) then
				return false, limit
			end
		end
	end
	return true
end

function MV:DescribeGSEVersion(item)
	if not item or item.protected or type(item.actions) ~= "table" then return "" end
	local lines = {}
	local function addBlocks(blocks, depth)
		if type(blocks) ~= "table" or depth > 8 or #lines >= 80 then return end
		local prefix = string.rep("  ", depth)
		for position, block in ipairs(blocks) do
			if #lines >= 80 then return end
			if type(block) == "table" then
				local kind = type(block.Type) == "string" and block.Type or "Action"
				local detail = ({
					Loop = block.StepFunction or "Sequential",
					Repeat = block.Interval or block.Repeat,
					Pause = block.Clicks or block.MS,
					If = block.Variable,
					Embed = block.Sequence or block.SequenceName or block.SequenceID,
					Action = block.spell or block.item or block.toy or block.macrotext or block.macro,
				})[kind]
				detail = type(detail) == "string" and detail:gsub("%c", " "):sub(1, 58)
					or type(detail) == "number" and tostring(detail) or ""
				lines[#lines + 1] = ("%s%d. %s%s%s"):format(prefix, position, kind,
					block.Disabled and " (disabled)" or "", detail ~= "" and "  " .. detail or "")
				if kind == "If" then
					for branch, label in ipairs({ "True", "False" }) do
						if type(block[branch]) == "table" and #lines < 80 then
							lines[#lines + 1] = prefix .. "  " .. label
							addBlocks(block[branch], depth + 2)
						end
					end
				elseif kind == "Loop" then
					addBlocks(block, depth + 1)
				end
			end
		end
	end
	addBlocks(item.actions, 0)
	if #lines == 80 then lines[#lines + 1] = "More blocks are available in GSE." end
	return table.concat(lines, "\n")
end

function MV:PreviewGSEVersion(item)
	if not item then return nil, "Choose a sequence version." end
	if item.protected then return nil, "Open this protected sequence in GSE." end
	local actions = item.actions
	if type(actions) ~= "table" then return nil, "This version has no action blocks." end
	local settings = self:ReadMakerGSEOptions()
	local root = actions[1]
	local last = #actions
	local tail = actions[last]
	-- Preserve a whole-tree loop and a final click pause as editable export settings.
	-- A sequential inner loop fits the Maker tree only when it can be expanded in place.
	if type(tail) == "table" and not tail.Disabled and tail.Type == "Pause" and not tail.MS then
		settings.pause = wholeNumber(tail.Clicks, 2, 12)
		if not settings.pause then return nil, "This version has a pause outside Maker’s 2–12 press range." end
		local trimmed = {}
		for key, value in pairs(actions) do if key ~= last then trimmed[key] = value end end
		actions = trimmed
		last = last - 1
	end
	if last == 1 and type(root) == "table" and root.Type == "Loop" and not root.Disabled then
		for key in pairs(actions) do
			if type(key) == "number" and key ~= 1 then return nil, "The GSE top-level blocks are not an ordered list." end
		end
		local order = root.StepFunction or "Sequential"
		local directlyEditable = true
		for _, block in ipairs(root) do
			if type(block) ~= "table" or (block.Type and block.Type ~= "Action" and block.Type ~= "Pause") then
				directlyEditable = false
				break
			end
		end
		if directlyEditable or order == "Sequential" then
			settings.order = order
			settings.copies = wholeNumber(root.Repeat or 1, 1, 20)
			local options = self:ReadMakerGSEOptions(settings)
			if options.order ~= settings.order or not settings.copies then
				return nil, "This version uses a loop order or count that needs GSE."
			end
			actions = root
		end
	end
	local steps = {}
	local ok, reason = flattenBlocks(actions, steps, 1, "", item.embedSources, { [item] = true })
	if not ok then return nil, reason end
	if #steps == 0 then return nil, "This version has no active action blocks." end
	return steps, nil, settings
end

function MV:ImportGSEVersion(item, mode)
	local steps, reason, settings = self:PreviewGSEVersion(item)
	if not steps then return false, reason end
	mode = mode == "native" and "native" or "press"
	local resets = item.combatReset and { combat = true } or {}
	local name = item.name:sub(1, self.MAX_NAME)
	local label = self:MakerImportLabel(name)
	local created, errorMessage = self:NameMakerDraft(label, "new")
	if not created then return false, errorMessage end
	self:ApplyMakerString({
		name = name, mode = mode, resets = resets, seconds = self.SEQUENCE_RESET_SECONDS, steps = steps, gse = settings,
	})
	return true, label
end

function MV:ExportMakerForGSE(maker, order, repetitions, pause)
	if #maker.steps == 0 then return nil, "Add a step before exporting." end
	if order ~= "Sequential" and order ~= "Priority" and order ~= "ReversePriority" then
		return nil, "Choose a loop order."
	end
	repetitions = wholeNumber(repetitions, 1, 20)
	pause = tostring(pause or "")
	if pause == "" or pause == "0" then pause = 0 else pause = wholeNumber(pause, 2, 12) end
	if not repetitions then return nil, "Set loop copies to a whole number from 1 to 20." end
	if not pause then return nil, "Leave pause empty or enter 2 to 12 presses." end
	local mark = {}
	for index, step in ipairs(maker.steps) do
		if step.kind == "pause" then
			local count = self:MakerPauseCount(step.value)
			if not count or count < 2 then return nil, ("Step %d. GSE pauses need at least two presses."):format(index) end
			mark[#mark + 1] = { Type = "Pause", Clicks = count }
		else
			local lines, reason = self:MakerStepLines(step)
			if not lines then return nil, ("Step %d. %s"):format(index, reason) end
			local body = table.concat(lines, "\n")
			if body == "" or #body > self.MAX_BODY then return nil, ("Step %d needs 1 to %d command bytes."):format(index, self.MAX_BODY) end
			mark[#mark + 1] = { Type = "Action", type = "macro", macro = body }
		end
	end
	local actions = mark
	if order ~= "Sequential" or repetitions > 1 then
		mark.Type, mark.StepFunction, mark.Repeat = "Loop", order, tostring(repetitions)
		actions = { mark }
	end
	if pause > 0 then actions[#actions + 1] = { Type = "Pause", Clicks = pause } end
	local name = maker.name:gsub("[^%w_]", "_")
	if not name:find("[%w]") then name = "MacroVault_Sequence" end
	local _, _, _, interface = GetBuildInfo()
	local sequence = {
		MetaData = { Name = name, Default = 1, SpecID = 0, GSEVersion = GSE_FORMAT_VERSION, TOC = tonumber(interface) },
		Versions = { { Actions = actions, InbuiltVariables = { Combat = maker.resets and maker.resets.combat or nil } } },
	}
	local payload = { type = "COLLECTION", payload = { Sequences = { [name] = sequence }, ElementCount = 1 } }
	local api, reason = codec()
	if not api then return nil, reason end
	local ok, encoded = pcall(function()
		return api.EncodeBase64(api.CompressString(api.SerializeCBOR(payload)))
	end)
	if not ok or type(encoded) ~= "string" then return nil, "WoW could not encode the GSE share." end
	return SHARE_PREFIX .. encoded, name, { order = order, copies = repetitions, pause = pause }
end
