-- MacroVaultPro - built-in tool palette and macro library
local ADDON_NAME, MV = ...

local ICONS = {
	debug   = "Interface\\Icons\\INV_Misc_Spyglass_02",
	note    = "Interface\\Icons\\INV_Misc_Note_01",
	scroll  = "Interface\\Icons\\INV_Scroll_03",
	gear    = "Interface\\Icons\\INV_Misc_Gear_01",
	target  = "Interface\\Icons\\Ability_Hunter_MarkedForDeath",
	focus   = "Interface\\Icons\\Spell_Holy_MagicalSentry",
	sword   = "Interface\\Icons\\Ability_Warrior_Charge",
	trinket = "Interface\\Icons\\INV_Jewelry_TrinketPVP_01",
	mark    = "Interface\\Icons\\Ability_Hunter_SniperShot",
}

local function mouseoverFrame()
	if type(GetMouseFoci) == "function" then
		local frames = GetMouseFoci()
		return frames and frames[1]
	end
	if type(GetMouseFocus) == "function" then return GetMouseFocus() end
end

-- Instant tools. These call the client's own slash command handlers, so they
-- behave exactly as if the command were typed into chat.
MV.TOOLS = {
	{
		label = "Frame stack",
		icon  = ICONS.debug,
		cmd   = "/fstack",
		desc  = "Toggle the frame stack tooltip for whatever is under your cursor.",
	},
	{
		label = "Frame stack + hidden",
		icon  = ICONS.debug,
		cmd   = "/fstack true",
		desc  = "Same as /fstack, but also lists hidden frames.",
	},
	{
		label = "Event trace",
		icon  = ICONS.scroll,
		cmd   = "/etrace",
		showNativeWindow = true,
		desc  = "Toggle Blizzard's event trace window.",
	},
	{
		label  = "Build info",
		icon   = ICONS.note,
		detail = "GetBuildInfo(), run in Lua",
		desc   = "Print the client's interface version (Forever is 16001).",
		-- Read in Lua rather than through /dump, so it works whatever the client
		-- does with its own slash commands.
		run    = function()
			if type(GetBuildInfo) ~= "function" then
				MV:Notify("This client does not report its build.", true)
				return
			end
			local ok, version, build, _, toc = pcall(GetBuildInfo)
			if not ok then
				MV:Notify("This client does not report its build.", true)
				return
			end
			MV:Notify(("client %s (build %s), interface %s"):format(
				tostring(version), tostring(build), tostring(toc)))
		end,
	},
	{
		label = "API browser",
		icon  = ICONS.note,
		cmd   = "/api",
		desc  = "Open the API documentation browser.",
	},
	{
		label = "Macro window",
		icon  = ICONS.gear,
		desc  = "Open the game's own macro window.",
		run   = function()
			local ok, err = MV:OpenMacroUI()
			if ok then
				MV:Notify("Opened the macro window.")
			else
				MV:Notify(err or "Could not open the macro window.", true)
			end
		end,
	},
	{
		label = "Reload UI",
		icon  = ICONS.gear,
		cmd   = "/reload",
		desc  = "Reload the interface after changing addon files.",
	},
	{
		label = "Script errors on",
		icon  = ICONS.debug,
		cmd   = "/console scriptErrors 1",
		desc  = "Show Lua errors in a popup so you can see what broke.",
	},
	{
		label = "Script errors off",
		icon  = ICONS.debug,
		cmd   = "/console scriptErrors 0",
		desc  = "Hide the Lua error popup again.",
	},
	{
		label = "Taint log",
		icon  = ICONS.note,
		cmd   = "/console taintLog 1",
		desc  = "Enable the taint log (Logs\\taint.log). A reload is needed.",
	},
	{
		label = "Mouseover frame",
		icon  = ICONS.debug,
		desc  = "Print the name and type of the frame under your cursor.",
		run   = function()
			local frame = mouseoverFrame()
			if not frame then
				MV:Notify("No frame under the cursor.")
				return
			end
			local name = frame.GetName and frame:GetName() or nil
			local kind = frame.GetObjectType and frame:GetObjectType() or "Frame"
			MV:Notify(("%s  (%s)"):format(name or "<anonymous frame>", kind))
		end,
	},
	{
		label  = "Dump mouseover frame",
		icon   = ICONS.note,
		detail = "Inspect the frame under the cursor",
		desc   = "Print the frame under your cursor, its type and whether it is shown.",
		-- Inspected in Lua rather than through /dump, so no chat parser is needed.
		run    = function()
			local frame = mouseoverFrame()
			if not frame then
				MV:Notify("No frame under the cursor - point at something and try again.", true)
				return
			end

			local name = frame.GetName and frame:GetName() or nil
			local kind = frame.GetObjectType and frame:GetObjectType() or "Frame"
			local shown = (frame.IsShown and frame:IsShown()) and "shown" or "hidden"
			MV:Notify(("%s  (%s, %s)"):format(name or "<anonymous frame>", kind, shown))
		end,
	},
}

-- Ready-made macros. "Create" turns one into a real in-game macro; the body is
-- plain macro text, 255 characters maximum.
local nextId = 0
local function entry(group, label, icon, body, desc)
	nextId = nextId + 1
	return {
		id = nextId,
		key = nextId,
		group = group,
		label = label,
		icon = icon,
		body = body,
		desc = desc,
	}
end

MV.LIBRARY = {
	-- Targeting
	entry("Targeting", "Mouseover target", ICONS.target,
		"/target [@mouseover,harm,nodead]",
		"Target the hostile unit under your cursor."),
	entry("Targeting", "Mouseover target (any)", ICONS.target,
		"/target [@mouseover,exists,nodead]",
		"Target anything under your cursor, friendly or hostile."),
	entry("Targeting", "Mouseover focus", ICONS.focus,
		"/focus [@mouseover,exists,nodead][]",
		"Focus the unit under your cursor, falling back to your target."),
	entry("Targeting", "Mouseover's target", ICONS.target,
		"/target [@mouseovertarget,harm,nodead]",
		"Target whatever the unit under your cursor is targeting."),
	entry("Targeting", "Clear target", ICONS.target,
		"/cleartarget",
		"Drop your current target."),
	entry("Targeting", "Last target", ICONS.target,
		"/targetlasttarget",
		"Swap back to your previous target."),
	entry("Targeting", "Nearest enemy", ICONS.sword,
		"/targetenemy",
		"Target the closest enemy."),
	entry("Targeting", "Assist mouseover", ICONS.focus,
		"/assist mouseover",
		"Take the mouseover unit's target as your own."),
	entry("Targeting", "Skull marker", ICONS.mark,
		"/tm 8",
		"Put the skull raid marker on your target."),
	entry("Targeting", "Clear marker", ICONS.mark,
		"/tm 0",
		"Clear the raid marker from your target."),

	-- Utility
	entry("Utility", "Trinket 1", ICONS.trinket,
		"#showtooltip 13\n/use 13",
		"Use your top trinket, with its tooltip and cooldown on the button."),
	entry("Utility", "Both trinkets", ICONS.trinket,
		"#showtooltip 13\n/use 13\n/use 14",
		"Use both trinket slots in one press."),
	entry("Utility", "Start attack", ICONS.sword,
		"/startattack",
		"Start auto-attacking your target (melee classes)."),
	entry("Utility", "Stop casting", ICONS.sword,
		"/stopcasting",
		"Interrupt whatever you are casting right now."),
	entry("Utility", "Dismount", ICONS.gear,
		"/dismount",
		"Get off your mount."),
	entry("Utility", "Sit / stand", ICONS.gear,
		"/sit",
		"Sit down, or stand up if you are sitting."),
	entry("Utility", "Follow", ICONS.gear,
		"/follow",
		"Follow your current target."),
	entry("Utility", "Stopwatch", ICONS.gear,
		"/stopwatch",
		"Toggle the stopwatch."),
	entry("Utility", "Ready check", ICONS.note,
		"/readycheck",
		"Start a ready check in your party or raid."),
	entry("Utility", "Roll 100", ICONS.note,
		"/roll 100",
		"Roll 1-100 in group chat."),
	entry("Utility", "Played time", ICONS.note,
		"/played",
		"Print how long this character has been played."),

	-- Development
	entry("Development", "Frame stack", ICONS.debug,
		"/fstack",
		"Toggle the frame stack tooltip under your cursor."),
	entry("Development", "Event trace", ICONS.scroll,
		"/etrace",
		"Toggle the event trace window."),
	entry("Development", "Dump mouseover frame", ICONS.note,
		"/run local f = GetMouseFoci and GetMouseFoci()[1] or GetMouseFocus and GetMouseFocus(); print(f and (f:GetName() or tostring(f)) or \"none\")",
		"Print the name of the frame under your cursor from a macro."),
	entry("Development", "Script errors", ICONS.debug,
		"/console scriptErrors 1",
		"Turn the Lua error popup on."),
	entry("Development", "Reload UI", ICONS.gear,
		"/reload",
		"Reload the interface."),
}

-- Keep the original entries above in their existing order for saved selections.
local recipes = {
	{ "Targeting", "Clear Focus", ICONS.focus, "/clearfocus [@focus,exists]",
		"Clear your focus while keeping your current target." },
	{ "Targeting", "Focus Enemy", ICONS.focus, "/focus [@mouseover,harm,nodead][harm,nodead]",
		"Save a living hostile mouseover as focus. Falls back to a living hostile target." },
	{ "Targeting", "Focus Ally", ICONS.focus, "/focus [@mouseover,help,nodead][help,nodead]",
		"Save a living friendly mouseover as focus. Falls back to a living friendly target." },
	{ "Targeting", "Focus Tgt Target", ICONS.focus, "/focus [@targettarget,exists,nodead]",
		"Focus the unit your current target is targeting. Useful when the tank changes targets." },
	{ "Targeting", "Assist Focus", ICONS.sword, "/assist [@focus,help,nodead]",
		"Switch to the target of a living friendly focus." },
	{ "Targeting", "Assist Party One", ICONS.sword, "/assist [@party1,exists,nodead]",
		"Switch to the target of the first other player in your party list. Check their position after a group change." },
	{ "Targeting", "Last Enemy", ICONS.target, "/targetlastenemy [noharm][dead]\n/cleartarget [dead]",
		"Reacquire your previous enemy when you lack a living enemy target. Clear the result if it is dead." },
	{ "Targeting", "Find Live Enemy", ICONS.target, "/targetenemy [noharm][dead]\n/cleartarget [dead]",
		"Find the nearest enemy only if the current target is missing, friendly, or dead." },
	{ "Targeting", "Find Live Ally", ICONS.focus, "/targetfriend [nohelp][dead]\n/cleartarget [dead]",
		"Find a nearby friendly unit when you lack a living allied target." },
	{ "Targeting", "Clear and Stop", ICONS.sword, "/stopattack\n/cleartarget",
		"Stop auto-attacks and drop the target together before switching to another enemy." },
	{ "Utility", "Shift Cancel", ICONS.sword, "/stopcasting [mod:shift]",
		"Cancel the current cast only when you hold Shift, so an ordinary press has no effect." },
	{ "Utility", "Acquire & Swing", ICONS.sword, "/targetenemy [noharm][dead]\n/startattack [harm,nodead]",
		"Keep your living hostile target or acquire an enemy before turning on auto-attack." },
	{ "Utility", "Stop Auto Attack", ICONS.sword, "/stopattack",
		"Stop weapon swings while keeping the target selected. Useful before crowd control." },
	{ "Targeting", "Mark Star", "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1", "/tm 1",
		"Give your current target a Star. Group marking permissions still apply." },
	{ "Targeting", "Mark Cross", "Interface\\TargetingFrame\\UI-RaidTargetingIcon_7", "/tm 7",
		"Mark your current target with Cross to identify the next enemy." },
	{ "Targeting", "Mark Square", "Interface\\TargetingFrame\\UI-RaidTargetingIcon_6", "/tm 6",
		"Mark your current target with Square to call out the trap or control target." },
	{ "Targeting", "Mark Moon", "Interface\\TargetingFrame\\UI-RaidTargetingIcon_5", "/tm 5",
		"Mark your current target with Moon to identify the crowd-control target." },
	{ "Targeting", "Mark Triangle", "Interface\\TargetingFrame\\UI-RaidTargetingIcon_4", "/tm 4",
		"Mark your current target with Triangle so the group can spot your assigned enemy." },
	{ "Utility", "Party Ready", ICONS.note, "/p Ready when you are.",
		"Tell the party you are ready after a pause. Customize the text for your group." },
	{ "Utility", "Raid Check In", ICONS.note, "/raid Ready on my side.",
		"Check in with your raid group with a short, editable message." },
	{ "Utility", "Guild Group Up", ICONS.note, "/g Anyone up for a group?",
		"Ask your guild to group up. Edit the message to include a dungeon or quest." },
	{ "Utility", "Say Wait", ICONS.note, "/s One moment, please.",
		"Ask nearby players to wait briefly without opening chat." },
	{ "Utility", "Party Pull Soon", ICONS.note, "/p Pulling in 5. Get ready!",
		"Announce the next pull to the party. This is a chat message. Count down before you pull." },
	{ "Utility", "Raid Lockouts", ICONS.scroll, "/raidinfo",
		"Open your saved raid lockouts before joining a group." },
	{ "Utility", "Use Gloves", ICONS.gear, "#showtooltip 10\n/use 10",
		"Use the active effect on your equipped gloves. Requires gloves with an on-use effect." },
	{ "Utility", "Bottom Trinket", ICONS.trinket, "#showtooltip 14\n/use 14",
		"Use the lower trinket slot on its own." },
	{ "Utility", "Trinket Choice", ICONS.trinket, "#showtooltip [mod:shift] 14; 13\n/use [mod:shift] 14; 13",
		"Use the top trinket on a normal press and the bottom one while holding Shift." },
	{ "Utility", "Hearthstone", "Interface\\Icons\\INV_Misc_Rune_01", "#showtooltip item:6948\n/use item:6948",
		"Use the standard Hearthstone from your bags. Stay still while it casts." },
	{ "Utility", "Fishing Gear", "Interface\\Icons\\Trade_Fishing", "/equipset [nocombat] Fishing",
		"Save an equipment set with your fishing gear named Fishing, or customize the name to match your set." },
	{ "Utility", "Shift Dismount", ICONS.gear, "/stopmacro [nomod:shift]\n/dismount",
		"Hold Shift to dismount deliberately. Use this in place of a single-press dismount button." },
}
for _, recipe in ipairs(recipes) do
	MV.LIBRARY[#MV.LIBRARY + 1] = entry(recipe[1], recipe[2], recipe[3], recipe[4], recipe[5])
end

-- Lessons use the same record shape as templates, but only open in Editor.
-- Replace example spell and item names with ones available to your character.
MV.MACRO_SKILL_BRANCHES = {
	{ label = "Commands", icon = ICONS.sword, lessons = {
		entry("Commands", "Tooltip & icon", ICONS.note, "#showtooltip Fireball\n/cast Fireball",
			"Use the question-mark icon to follow the spell or item. #showtooltip accepts an explicit spell or item. #show controls the icon without adding the tooltip."),
		entry("Commands", "Cast & use", ICONS.sword, "#showtooltip\n/cast Fireball\n/use 13",
			"/cast takes a spellbook name. /use takes an item name or an equipment slot such as 13 or 14. Slot 13 is the top trinket."),
		entry("Commands", "Cast sequence", ICONS.sword, "#showtooltip\n/castsequence reset=target/combat/10 Fireball, Frostbolt",
			"Comma-separated actions advance on successful casts, one press at a time. Reset options use slashes. A seconds reset counts idle time between presses."),
		entry("Commands", "Target & focus", ICONS.target, "/target [@mouseover,exists]\n/focus [exists]",
			"Use /target, /targetexact, /assist, /targetlasttarget, /focus or /clearfocus as available. A target unit in brackets applies only to that command."),
		entry("Commands", "Stop & equip", ICONS.gear, "/stopmacro [combat]\n/equip Fishing Pole",
			"/stopmacro skips later lines when its condition matches. Also explore /stopcasting, /cancelaura, /cancelform, /equip and /equipslot on your client."),
		entry("Commands", "Pet & button", ICONS.sword, "/petattack [@target,harm,nodead]",
			"Pet commands depend on your class. /click targets a named UI button where the client supports it. It is not a general mechanism for chaining player macros."),
		entry("Commands", "Chat & tokens", ICONS.note, "/say Hello, %t",
			"%t substitutes your target in supported chat commands. Common channels include /s, /p, /raid, /rw, /w and /emote. Avoid posting test macros to a group."),
		{ label = "Client command index", icon = ICONS.scroll, commandIndex = true,
			desc = "Browse slash aliases exposed by this client and loaded add-ons. The list can change when add-ons load. Consult the related skill for command arguments." },
	} },
	{ label = "Conditions", icon = ICONS.target, lessons = {
		entry("Conditions", "Unit targets", ICONS.target, "/cast [@mouseover,help,nodead][@player] Heal",
			"Use @player, @target, @mouseover, @focus, @pet, @targettarget or supported party and raid units. @cursor is for ground targeting where supported."),
		entry("Conditions", "And, or, fallback", ICONS.note, "/cast [@mouseover,help,nodead][help,nodead] Heal; [harm,nodead] Smite; [] Heal",
			"Commas require all tests in a bracket. Adjacent bracket groups offer alternatives for the same action. A semicolon starts another action. [] is an unconditional fallback."),
		entry("Conditions", "Unit state", ICONS.target, "/cast [@mouseover,exists,harm,nodead] Smite",
			"Test exists, help, harm, dead or nodead on the selected unit. These tests check unit state. They do not test health percentage or spell cooldown."),
		entry("Conditions", "Modifiers & buttons", ICONS.gear, "/cast [mod:shift] Heal; [mod:ctrl/alt] Flash Heal; [nomod] Smite",
			"mod tests Shift, Ctrl or Alt. Values separated by / are alternatives. Also check button:2 or btn:2 for supported mouse-button binds."),
		entry("Conditions", "Combat & travel", ICONS.sword, "/stopmacro [combat]\n/cast [swimming] Aquatic Form; [outdoors] Travel Form",
			"Common state tests include combat, nocombat, mounted, swimming, outdoors and indoors. Flying and flyable support depends on the client."),
		entry("Conditions", "Forms & equipment", ICONS.gear, "/cast [form:1] Growl; [noform] Bear Form",
			"form and stance indices depend on your character. Other client-dependent tests include equipped, actionbar, bonusbar, spec and known."),
		entry("Conditions", "Group & channel", ICONS.focus, "/stopmacro [channeling]\n/cast [group:party/raid,help] Heal",
			"group can distinguish party and raid. Some clients also expose channeling:Spell, pet, vehicleui, overridebar and related action-bar states."),
	} },
	{ label = "Lua via /run", icon = ICONS.debug, lessons = {
		entry("Lua", "Variables & values", ICONS.note, "/run local name = \"MacroVault\"; local count = 2; print(name, count, true, nil)",
			"Use local for variables in this line. Lua values include numbers, strings, booleans, nil, tables and functions. Globals may be shared for the session."),
		entry("Lua", "Expressions", ICONS.note, "/run local n = 3; print(n * 2, n >= 2, \"Count: \" .. n, not false, n ~= 0)",
			"Use == and ~= for comparisons, and/or/not for logic, .. to join strings, and # for the length of a string or dense array."),
		entry("Lua", "Arrays", ICONS.scroll, "/run local a = {\"one\", \"two\"}; table.insert(a, \"three\"); print(a[1], #a); for i,v in ipairs(a) do print(i,v) end",
			"Lua arrays are tables, conventionally indexed from 1. Use a[i], #a, ipairs, table.insert and table.remove. Avoid holes when using # or ipairs."),
		entry("Lua", "Maps & fields", ICONS.scroll, "/run local t = {mode = \"demo\", [\"max-count\"] = 3}; print(t.mode, t[\"max-count\"]); for k,v in pairs(t) do print(k,v) end",
			"Tables can use named or numeric keys. t.mode is shorthand for t[\"mode\"]. pairs visits entries in an unspecified order. Assign nil to remove a field."),
		entry("Lua", "Branches & loops", ICONS.gear, "/run local n = 3; if n > 1 then for i = 1,n do print(i) end elseif n == 1 then print(\"one\") else print(\"none\") end",
			"Use if/elseif/else/end, numeric or generic for, while, repeat/until and break. Keep loops bounded. These expressions cannot automate protected combat actions."),
		entry("Lua", "Functions & returns", ICONS.debug, "/run local function sum(a,b) return a+b, a-b end; local total,diff = sum(5,2); print(total,diff)",
			"Functions can be local, take parameters and return multiple values. f(...) accepts extra arguments. obj:method(x) passes obj as the first argument."),
		entry("Lua", "Client APIs", ICONS.debug, "/run local name = UnitName(\"player\"); print(name or \"Unknown\")",
			"/run and /script execute one Lua line. Client APIs and restrictions vary. Use client data for display and debugging. Protected actions still use macro commands."),
		entry("Lua", "Scope & persistence", ICONS.note, "/run MVPExampleCount = (MVPExampleCount or 0) + 1; print(MVPExampleCount)",
			"Local variables end with the script. A uniquely named global can survive another press in the same session. Persistence across reloads requires add-on SavedVariables."),
	} },
}

local CLASS_EXAMPLES = {
	DRUID   = { "Druid", "Wrath", "Moonfire", "Healing Touch", "staves" },
	HUNTER  = { "Hunter", "Serpent Sting", "Arcane Shot", nil, "bows" },
	MAGE    = { "Mage", "Fireball", "Frostbolt", nil, "wands" },
	PALADIN = { "Paladin", "Judgement", "Seal of Righteousness", "Holy Light", "shields" },
	PRIEST  = { "Priest", "Smite", "Shadow Word: Pain", "Lesser Heal", "wands" },
	ROGUE   = { "Rogue", "Sinister Strike", "Eviscerate", nil, "daggers" },
	SHAMAN  = { "Shaman", "Lightning Bolt", "Earth Shock", "Healing Wave", "shields" },
	WARLOCK = { "Warlock", "Shadow Bolt", "Corruption", nil, "wands" },
	WARRIOR = { "Warrior", "Heroic Strike", "Rend", nil, "shields" },
}

local SKILL_USES = {
	["Tooltip & icon"] = {
		"Show {spell}'s tooltip on your action bar and cast it when you press the button.",
		"#showtooltip {spell}\n/cast {spell}",
	},
	["Cast & use"] = {
		"Put {spell} and your top trinket slot on one key. Hold Shift to use the trinket.",
		"#showtooltip\n/use [mod:shift] 13\n/cast [nomod] {spell}",
	},
	["Cast sequence"] = {
		"Open with {alternate}, then use {spell} on the next successful press. Change target or wait to reset.",
		"#showtooltip\n/castsequence reset=target/combat/10 {alternate}, {spell}",
	},
	["Target & focus"] = {
		"Hold Shift to set an enemy under your mouse as focus. Press normally to use {spell} on that focus.",
		"/focus [mod:shift,@mouseover,harm,nodead]\n/cast [nomod,@focus,harm,nodead] {spell}",
	},
	["Stop & equip"] = {
		"Hold Shift out of combat to equip a Fishing Pole. Press normally to cast {spell}.",
		"/cast [nomod] {spell}\n/stopmacro [combat]\n/equip [mod:shift] Fishing Pole",
	},
	["Pet & button"] = {
		"Send an active pet at your target. Without a pet, the button tries {spell} instead.",
		"/petattack [pet,@target,harm,nodead]\n/cast [nopet,harm,nodead] {spell}",
	},
	["Chat & tokens"] = {
		"Call out the target you want to use {spell} on. The macro says the target's name in local chat.",
		"/say Using {spell} on %t",
	},
	["Client command index"] = {
		"Try the /cast alias with {spell}, then browse the aliases exposed by this client below.",
		"#showtooltip {spell}\n/cast {spell}",
	},
	["Unit targets"] = {
		"{unitUse}",
		"/cast {unitClause} {unitSpell}",
	},
	["And, or, fallback"] = {
		"Use {alternate} on a living enemy under your cursor or on your target. Otherwise try {spell}.",
		"/cast [@mouseover,harm,nodead][harm,nodead] {alternate}; [] {spell}",
	},
	["Unit state"] = {
		"Use {spell} only when the unit under your mouse exists, is hostile, and is alive.",
		"/cast [@mouseover,exists,harm,nodead] {spell}",
	},
	["Modifiers & buttons"] = {
		"Hold Shift, Ctrl, or Alt for {alternate}. Press without a modifier for {spell}.",
		"/cast [mod:shift/ctrl/alt] {alternate}; [nomod] {spell}",
	},
	["Combat & travel"] = {
		"Choose {spell} in combat. Out of combat and outdoors, summon your mount by name.",
		"/cast [combat] {spell}\n/use [nocombat,outdoors,nomounted] MOUNT NAME",
	},
	["Forms & equipment"] = {
		"Use {alternate} when you have {equipment} equipped. Otherwise use {spell}.",
		"/cast [equipped:{equipment}] {alternate}; [] {spell}",
	},
	["Group & channel"] = {
		"Use {spell} on an enemy while grouped. If you're channeling, the macro stops first.",
		"/stopmacro [channeling]\n/cast [group:party/raid,harm,nodead] {spell}",
	},
	["Variables & values"] = {
		"Save {spell} in a local variable and print it next to a flag for practice mode.",
		'/run local spell, practice = "{spell}", true; print(spell, practice)',
	},
	["Expressions"] = {
		"Show the length of {spell}'s name and check if it fits in a 16-character macro name.",
		'/run local n = #"{spell}"; print("Spell name: " .. n, n <= 16)',
	},
	["Arrays"] = {
		"Keep an ordered practice list for {class} and print each spell with its position.",
		'/run local spells = {"{alternate}"}; table.insert(spells, "{spell}"); for i,v in ipairs(spells) do print(i,v) end',
	},
	["Maps & fields"] = {
		"Give your {class} spells opener and follow-up roles, then retrieve the opener by name.",
		'/run local rotation = {opener="{alternate}", followup="{spell}"}; print(rotation.opener, rotation["followup"])',
	},
	["Branches & loops"] = {
		"Print the {class} practice order when you have a target. Otherwise print a reminder.",
		'/run if UnitExists("target") then for i,spell in ipairs({"{alternate}", "{spell}"}) do print(i,spell) end else print("Pick a target first") end',
	},
	["Functions & returns"] = {
		"Use a helper function to return {spell} and {alternate} as two separate values.",
		'/run local function spells() return "{spell}", "{alternate}" end; local first, second = spells(); print(first, second)',
	},
	["Client APIs"] = {
		"Read your live class and target, then print them next to {spell} as a practice prompt.",
		'/run local class = UnitClass("player"); local name = UnitName("target"); print(class, name or "No target", "{spell}")',
	},
	["Scope & persistence"] = {
		"Count presses of a {spell} practice button until you reload. This counter does not cast the spell.",
		'/run MVPExampleCount = (MVPExampleCount or 0) + 1; print("{spell}", MVPExampleCount)',
	},
}

function MV:MacroSkillExample(skill)
	local class, classFile
	if type(UnitClass) == "function" then class, classFile = UnitClass("player") end
	local profile = CLASS_EXAMPLES[classFile] or CLASS_EXAMPLES.MAGE
	local _, spell, alternate, heal, equipment = unpack(profile, 1, 5)
	local values = {
		class = class or profile[1],
		spell = spell,
		alternate = alternate,
		equipment = equipment,
		unitUse = heal and ("Heal a living ally under your mouse with %s, or heal yourself."):format(heal)
			or ("Try %s on a living enemy under your mouse, then fall back to your target."):format(spell),
		unitClause = heal and "[@mouseover,help,nodead][@player]" or "[@mouseover,harm,nodead][harm,nodead]",
		unitSpell = heal or spell,
	}
	local use = SKILL_USES[skill.label]
	local function render(template)
		return (template:gsub("{(%a+)}", values))
	end
	return {
		label = skill.label, icon = skill.icon,
		class = values.class,
		body = render(use[2]),
		use = render(use[1]),
	}
end

local SYNTAX_GROUPS = {
	{ "Tokens", ICONS.target, "condition", {
		{ "Living", "nodead" }, { "Dead", "dead" }, { "Hostile", "harm" }, { "Friendly", "help" },
		{ "Exists", "exists" }, { "Does not exist", "noexists" },
		{ "Shift held", "mod:shift" }, { "Ctrl held", "mod:ctrl" }, { "Alt held", "mod:alt" },
		{ "Any modifier", "mod" }, { "No modifier", "nomod" }, { "Right mouse button", "button:2" },
		{ "Middle mouse button", "btn:3" }, { "In combat", "combat" }, { "Out of combat", "nocombat" },
		{ "Mounted", "mounted" }, { "Unmounted", "nomounted" }, { "Swimming", "swimming" },
		{ "Outdoors", "outdoors" }, { "Indoors", "indoors" }, { "Flying", "flying" }, { "Can fly", "flyable" },
		{ "Form", "form:1" }, { "Stance", "stance:1" }, { "No form", "noform" }, { "Equipment", "equipped:shields" },
		{ "Action bar", "actionbar:1" }, { "Bonus bar", "bonusbar:1" }, { "Spec", "spec:1" }, { "Known spell ID", "known:133" },
		{ "In a group", "group" }, { "In a party", "group:party" }, { "In a raid", "group:raid" },
		{ "Channeling", "channeling" }, { "Has a pet", "pet" }, { "No pet", "nopet" },
		{ "Vehicle UI", "vehicleui" }, { "Override bar", "overridebar" },
	} },
	{ "Tokens", ICONS.focus, "condition", {
		{ "Target", "@target" }, { "Mouseover", "@mouseover" }, { "Focus", "@focus" }, { "Player", "@player" },
		{ "Cursor", "@cursor" }, { "No unit", "@none" }, { "Pet", "@pet" }, { "Target of target", "@targettarget" },
		{ "Focus target", "@focustarget" }, { "Party member 1", "@party1" }, { "Raid member 1", "@raid1" },
	} },
	{ "Tokens", ICONS.note, "raw", {
		{ "Unconditional fallback", "[]" }, { "Target name in chat", "%t" }, { "Focus name in chat", "%f" },
		{ "Open clause", "[" }, { "Close clause", "]" }, { "Require both (comma)", "," },
		{ "Alternative action (semicolon)", ";" }, { "Either value (slash)", "/" },
		{ "Reset on target", "reset=target" }, { "Reset on combat", "reset=combat" }, { "Reset after 10 seconds", "reset=10" },
		{ "Combined reset", "reset=target/combat/10" },
	} },
	{ "Lua", ICONS.note, "raw", {
		{ "Local variable", "local value = 1" }, { "Assignment", "value = 1" }, { "Number", "1" },
		{ "String", '"text"' }, { "True", "true" }, { "False", "false" }, { "Nil", "nil" },
		{ "Array", '{"first", "second"}' }, { "Empty table", "{}" }, { "Map", '{name = "value"}' },
		{ "Array element", "values[1]" }, { "Named field", "object.name" }, { "Indexed field", 'object["name"]' },
		{ "Append to array", "table.insert(values, item)" }, { "Remove array item", "table.remove(values, 1)" },
		{ "Array iteration", "for i, value in ipairs(values) do print(i, value) end" },
		{ "Map iteration", "for key, value in pairs(object) do print(key, value) end" },
		{ "If / elseif / else", 'if n > 1 then print(n) elseif n == 1 then print("one") else print("none") end' },
		{ "Numeric for loop", "for i = 1, 3 do print(i) end" }, { "While loop", "while n < 3 do n = n + 1 end" },
		{ "Repeat until", "repeat n = n + 1 until n >= 3" }, { "Break", "break" },
		{ "Local function", "local function double(n) return n * 2 end" }, { "Function value", "function(n) return n * 2 end" },
		{ "Function call", "double(2)" }, { "Method call", "object:method(value)" }, { "Variadic arguments", "..." },
		{ "Return values", "return first, second" }, { "Print values", "print(value)" }, { "Convert to number", "tonumber(value)" },
		{ "Convert to string", "tostring(value)" }, { "Value type", "type(value)" },
		{ "Unit name", 'UnitName("target")' }, { "Player class", 'UnitClass("player")' }, { "Unit exists", 'UnitExists("target")' },
		{ "Current health", 'UnitHealth("target")' }, { "Maximum health", 'UnitHealthMax("target")' },
		{ "Session counter", "MVPExampleCount = (MVPExampleCount or 0) + 1" },
	} },
}

local STATIC_COMMANDS = {
	"#show", "#showtooltip", "/help", "/s", "/say", "/p", "/party", "/g", "/guild", "/raid", "/rw", "/w", "/emote",
	"/cast", "/use", "/castsequence", "/castrandom", "/userandom", "/target", "/targetexact", "/targetlasttarget",
	"/targetenemy", "/targetfriend", "/assist", "/focus", "/clearfocus", "/cleartarget", "/startattack", "/stopattack",
	"/stopmacro", "/stopcasting", "/cancelaura", "/cancelform", "/equip", "/equipslot", "/equipset", "/petattack",
	"/petfollow", "/petstay", "/petpassive", "/petdefensive", "/petaggressive", "/click", "/run", "/script",
}

function MV:ClientSlashAliases()
	local aliases, seen = {}, {}
	for key, value in pairs(_G) do
		if type(key) == "string" and key:match("^SLASH_.+%d$") and type(value) == "string" and value:match("^/[^%s]+$") then
			local alias = value:lower()
			if not seen[alias] then
				seen[alias] = true
				aliases[#aliases + 1] = alias
			end
		end
	end
	table.sort(aliases)
	return aliases
end

function MV:MacroSyntaxCatalog(spells)
	local entries, seen = {}, {}
	local function add(group, label, value, role, icon, command, argument)
		local key = group .. "\031" .. role .. "\031" .. value
		if seen[key] then return end
		seen[key] = true
		entries[#entries + 1] = { key = key, name = label, group = group, text = value, role = role,
			icon = icon, command = command, argument = argument }
	end
	for _, command in ipairs(STATIC_COMMANDS) do add("Commands", command, command, "command", ICONS.scroll) end
	for _, command in ipairs(self:ClientSlashAliases()) do add("Commands", command, command, "command", ICONS.scroll) end
	for _, tool in ipairs(self.TOOLS) do
		if tool.cmd then add("Commands", tool.label, tool.cmd, "line", tool.icon) end
	end
	add("Commands", "Attack", "/startattack", "action", ICONS.sword, "/startattack")
	add("Tokens", "If", "if", "if", ICONS.gear)
	add("Tokens", "Is", "is", "is", ICONS.gear)
	add("Tokens", "And", "and", "and", ICONS.gear)
	for _, token in ipairs({ "Under", "Over", "35%", "Health" }) do
		add("Tokens", token, token:lower(), "health", ICONS.focus)
	end
	for _, group in ipairs(SYNTAX_GROUPS) do
		for _, token in ipairs(group[4]) do add(group[1], token[1], token[2], group[3], group[2]) end
	end
	for _, unit in ipairs({ { "party", 4 }, { "raid", 40 } }) do
		for i = 2, unit[2] do
			add("Tokens", unit[1] .. " member " .. i, "@" .. unit[1] .. i, "condition", ICONS.focus)
		end
	end
	for _, operator in ipairs({ "+", "-", "*", "/", "%", "^", "==", "~=", "<", ">", "<=", ">=", "and", "or", "not", "..", "#", "(", ")", ",", ";" }) do
		add("Lua", operator, operator, "raw", ICONS.gear)
	end
	for _, spell in ipairs(spells or {}) do
		add("Objects", spell.name, "/cast " .. spell.name, "action", spell.icon, "/cast", spell.name)
		add("Objects", spell.name .. " (name)", spell.name, "raw", spell.icon)
	end
	for _, macro in ipairs(self:GetMacros()) do
		if macro.body and macro.body ~= "" then add("Objects", macro.name, macro.body, "line", macro.icon) end
	end
	for slot = 1, 19 do
		local label = slot == 13 and "Top trinket" or slot == 14 and "Bottom trinket" or "Equipment slot " .. slot
		add("Objects", label, "/use " .. slot, "action", ICONS.trinket, "/use", tostring(slot))
	end
	for _, branch in ipairs(self.MACRO_SKILL_BRANCHES) do
		for _, skill in ipairs(branch.lessons) do
			local example = self:MacroSkillExample(skill)
			add("Examples", skill.label, example.body, "line", skill.icon)
		end
	end
	local pack = self:PlayerClassMacroPack()
	for _, template in ipairs(pack and pack.presets or {}) do
		add("Examples", template.label, template.body, "line", template.icon)
	end
	for _, template in ipairs(self.LIBRARY) do
		add("Examples", template.label, template.body, "line", template.icon)
	end
	return entries
end

local CONDITIONAL_COMMANDS = {
	["/cast"] = true, ["/use"] = true, ["/castsequence"] = true, ["/castrandom"] = true, ["/userandom"] = true,
	["/target"] = true, ["/targetexact"] = true, ["/assist"] = true, ["/focus"] = true, ["/clearfocus"] = true,
	["/cleartarget"] = true, ["/startattack"] = true, ["/stopattack"] = true, ["/stopmacro"] = true,
	["/stopcasting"] = true, ["/cancelaura"] = true, ["/cancelform"] = true, ["/equip"] = true, ["/equipslot"] = true,
	["/petattack"] = true, ["/petfollow"] = true, ["/petstay"] = true,
}

function MV:ComposeSyntaxLine(chips)
	if #chips == 0 then return nil, "Add an action, command, or expression." end
	local first = chips[1]
	if first.role == "line" then
		if #chips == 1 then return first.text end
		return nil, "Insert this complete example or macro on its own."
	end
	local command = first.command or (first.role == "command" and first.text)
	local arguments, conditions, chosen = {}, {}, {}
	if first.argument then arguments[1] = first.argument end
	local conditional, unit = false, nil
	for index = command and 2 or 1, #chips do
		local chip = chips[index]
		if chip.role == "health" then
			return nil, "WoW macros cannot use a health percentage as a condition."
		elseif chip.role == "if" and not conditional and command then
			if not CONDITIONAL_COMMANDS[command] then return nil, "This command does not use macro conditions here." end
			conditional = true
		elseif conditional and chip.role == "condition" then
			if chip.text:sub(1, 1) == "@" then
				if unit and chip.text ~= unit then return nil, "A condition group can use one target." end
				unit = chip.text
			elseif not chosen[chip.text] then
				chosen[chip.text] = true
				conditions[#conditions + 1] = chip.text
			end
		elseif conditional and (chip.role == "and" or chip.role == "is") then
			local previous, after = chips[index - 1], chips[index + 1]
			if not after then return nil, "Add a condition after " .. chip.name .. "." end
			if previous.role ~= "condition" or (after.role ~= "condition" and after.role ~= "health") then
				return nil, "Place " .. chip.name .. " between a target and a condition, or between two conditions."
			end
		elseif chip.role == "raw" then
			arguments[#arguments + 1] = chip.text
		else
			return nil, "Start with one action. Place targets and conditions after If."
		end
	end
	local conflict = self:MakerConditionConflict(conditions)
	if conflict then return nil, conflict end
	if unit then table.insert(conditions, 1, unit) end
	if conditional and #conditions == 0 then return nil, "Add a target or condition after If." end
	if not command then return table.concat(arguments, " ") end
	local bracket = #conditions > 0 and " [" .. table.concat(conditions, ",") .. "]" or ""
	local suffix = #arguments > 0 and " " .. table.concat(arguments, " ") or ""
	return command .. bracket .. suffix
end
