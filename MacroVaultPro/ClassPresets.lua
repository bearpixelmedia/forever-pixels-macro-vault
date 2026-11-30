local _, MV = ...

local modifiers = {
	enemy = "/cast [@mouseover,harm,nodead][harm,nodead] %s",
	focus = "/cast [mod:shift,@focus,harm,nodead][nomod:shift,@mouseover,harm,nodead][nomod:shift,harm,nodead] %s",
	interrupt = "/stopcasting [mod:shift,@focus,harm,nodead][nomod:shift,@mouseover,harm,nodead][nomod:shift,harm,nodead]\n/cast [mod:shift,@focus,harm,nodead][nomod:shift,@mouseover,harm,nodead][nomod:shift,harm,nodead] %s",
	heal = "/cast [mod:alt,@player][@mouseover,help,nodead][help,nodead][@player] %s",
	revive = "/cast [@mouseover,help,dead][help,dead] %s",
	melee = "/startattack [harm,nodead]\n/cast [harm,nodead] %s",
	direct = "/cast %s",
}

local controls = {
	enemy = "Press over a living enemy, or target one and press.",
	focus = "Press for mouseover or target. Hold Shift for focus.",
	interrupt = "Press to stop your cast and interrupt. Hold Shift for focus.",
	heal = "Press for mouseover, target, or self. Hold Alt to force self-cast.",
	revive = "Point at or target a fallen ally, then press.",
	melee = "Target a living enemy and press to attack.",
}

local roleIcons = {
	Control = "Spell_Nature_Sleep",
	Defense = "Spell_Holy_DevotionAura",
	Dispel = "Spell_Holy_DispelMagic",
	Healing = "Spell_Holy_Renew",
	Interrupt = "Ability_Kick",
	Movement = "Ability_Rogue_Sprint",
	Pet = "Ability_Hunter_BeastCall",
	Protection = "Ability_Warrior_ShieldWall",
	Recovery = "Spell_Holy_Resurrection",
	Restoration = "Spell_Nature_MagicImmunity",
	Retribution = "Spell_Holy_CrusaderStrike",
	Support = "Spell_Holy_SealOfProtection",
	Totems = "Spell_Nature_StoneSkinTotem",
}

local spellIcons = {
	["Holy Strike"] = "Spell_Holy_SealOfMight",
	Judgement = "Spell_Holy_RighteousFury",
	["Seal of Fury"] = "Spell_Holy_SealOfWrath",
	Rejuvenation = "Spell_Nature_Rejuvenation",
	Regrowth = "Spell_Nature_ResistNature",
	Corruption = "Spell_Shadow_AbominationExplosion",
	["Bane of Agony"] = "Spell_Shadow_CurseOfSargeras",
	Immolate = "Spell_Fire_Immolation",
	["Drain Life"] = "Spell_Shadow_LifeDrain02",
	["Life Tap"] = "Spell_Shadow_BurningSpirit",
	["Arcane Shot"] = "Ability_ImpalingBolt",
	["Serpent Sting"] = "Ability_Hunter_Quickshot",
	["Freezing Trap"] = "Spell_Frost_ChainsOfIce",
}

-- Columns are role, label, primary spell, cast pattern, use, and any extra spells.
-- Custom bodies use the same column as a cast pattern and supply their own lines.
local packs = {
	{ "DRUID", "Druid", "Spell_Nature_HealingTouch", {
		{ "Balance", "MO Moonfire", "Moonfire", "enemy", "Tag or refresh Moonfire on the enemy under your mouse. Falls back to your target." },
		{ "Balance", "Focus Roots", "Entangling Roots", "focus", "Root a hostile mouseover or target. Hold Shift to root focus without changing targets." },
		{ "Balance", "Faerie Fire", "Faerie Fire", "enemy", "Apply the caster armor debuff to a hostile mouseover or target." },
		{ "Feral tank", "MO Growl", "Growl", "enemy", "Taunt an enemy under your mouse or your target from Bear Form." },
		{ "Feral tank", "Bear Lacerate", "Lacerate", "melee", "Start swinging and use Lacerate on your current enemy from Bear Form." },
		{ "Feral damage", "Cat Shred", "Shred", "melee", "Start swinging and use Shred from Cat Form. Get behind your target for the positional requirement." },
		{ "Movement", "Druid Travel", "Travel Form", "/cast !Travel Form", "Enter Travel Form outdoors. Repeated presses keep the form active." },
		{ "Healing", "MO Rejuvenation", "Rejuvenation", "heal", "Apply your heal-over-time without changing targets. Hold Alt to heal yourself." },
		{ "Healing", "MO Regrowth", "Regrowth", "heal", "Heal a living ally under the mouse, then your target or yourself. Alt forces self-cast." },
		{ "Dispel", "MO Remove Curse", "Remove Curse", "heal", "Remove a curse from a living mouseover ally or your target. Alt forces self-cast." },
		{ "Recovery", "MO Rebirth", "Rebirth", "revive", "Combat-resurrect a dead ally under your cursor or your target. Bring the required reagent." },
		{ "Recovery", "MO Revive", "Revive", "revive", "Resurrect a dead ally under your cursor or your target outside combat." },
		{ "Healing", "MO Healing Touch", "Healing Touch", "heal", "Use your large direct heal on a mouseover ally or target. Hold Alt to heal yourself." },
	} },
	{ "HUNTER", "Hunter", "Ability_Hunter_MarkedForDeath", {
		{ "Ranged", "Start Auto Shot", "Auto Shot", "/cast [harm,nodead] !Auto Shot", "Start ranged auto-attacks on your target. Repeated presses keep Auto Shot active." },
		{ "Ranged", "MO Arcane Shot", "Arcane Shot", "enemy", "Hit a hostile mouseover or your target with Arcane Shot." },
		{ "Ranged", "MO Serpent Sting", "Serpent Sting", "enemy", "Apply Serpent Sting to multiple enemies without changing your main target." },
		{ "Utility", "MO Hunters Mark", "Hunter's Mark", "enemy", "Mark the enemy under your cursor for ranged attacks or mark your current target." },
		{ "Control", "Focus Concussive", "Concussive Shot", "focus", "Slow a hostile mouseover or target. Hold Shift to slow your focus target." },
		{ "Control", "Freezing Trap", "Freezing Trap", "direct", "Place a trap at your feet. Position it on the enemy's path and keep damage off the trapped target." },
		{ "Melee", "Raptor Attack", "Raptor Strike", "melee", "Keep melee swings going and use Raptor Strike when an enemy closes the gap." },
		{ "Defense", "Feign Safe", "Feign Death", "/stopattack\n/cast Feign Death", "Stop attacking and feign death. Your pet can still be in combat." },
		{ "Pet", "Pet Engage", "Call Pet", "/petfollow [mod:shift,pet]\n/petattack [nomod:shift,pet,@mouseover,harm,nodead][nomod:shift,pet,harm,nodead]", "Send your active pet at a hostile mouseover or target. Hold Shift to call it back." },
		{ "Pet", "Mend or Revive", "Mend Pet", "/cast [mod:shift] Revive Pet; [@pet,exists,dead] Revive Pet; [@pet,exists,nodead] Mend Pet", "Mend a living pet or revive a dead pet. Hold Shift to force a revive attempt if its unit is missing.", "Revive Pet" },
		{ "Aspects", "Monkey Aspect", "Aspect of the Monkey", "/cast !Aspect of the Monkey", "Switch to your defensive aspect. Repeated presses keep it active." },
		{ "Aspects", "Hawk or Cheetah", "Aspect of the Hawk", "/cast [mod:shift,nocombat] !Aspect of the Cheetah; !Aspect of the Hawk", "Use Hawk for ranged damage. Hold Shift out of combat to travel with Cheetah.", "Aspect of the Cheetah" },
		{ "Pet", "Pet Recall", "Call Pet", "/petpassive [pet]\n/petfollow [pet]", "Return an active pet to you and set it to Passive so it stays out of the next pull." },
	} },
	{ "MAGE", "Mage", "Spell_Frost_FrostBolt02", {
		{ "Frost", "MO Frostbolt", "Frostbolt", "enemy", "Slow and damage a hostile mouseover or your current target." },
		{ "Fire", "MO Fire Blast", "Fire Blast", "enemy", "Use instant damage on a living hostile mouseover or your current target." },
		{ "Fire / Frost", "MO Frostfire", "Frostfire Bolt", "enemy", "Cast Forever's dual-school bolt at a living hostile mouseover or your current target." },
		{ "Arcane", "MO Arc Missiles", "Arcane Missiles", "/cast [nochanneling,@mouseover,harm,nodead][nochanneling,harm,nodead] Arcane Missiles", "Target with your mouse and avoid clipping an active channel when you press again." },
		{ "Interrupt", "Focus Counter", "Counterspell", "interrupt", "Stop your cast and interrupt the hostile target. Hold Shift to interrupt focus." },
		{ "Control", "Focus Sheep", "Polymorph", "focus", "Sheep a mouseover or target. Hold Shift to refresh Polymorph on focus." },
		{ "Control", "Instant Nova", "Frost Nova", "/stopcasting\n/cast Frost Nova", "Cancel your cast and root nearby enemies without changing targets." },
		{ "Dispel", "MO Lesser Curse", "Remove Lesser Curse", "heal", "Decurse a living mouseover ally or your target. Hold Alt to decurse yourself." },
		{ "Defense", "Ice Block Toggle", "Ice Block", "/cancelaura [mod:shift] Ice Block\n/stopmacro [mod:shift]\n/stopcasting\n/cast Ice Block", "Press for emergency Ice Block. Hold Shift to cancel it deliberately." },
		{ "Movement", "Instant Blink", "Blink", "/stopcasting\n/cast Blink", "Cancel your cast and Blink in the direction you are facing." },
		{ "Group utility", "MO Intellect", "Arcane Intellect", "heal", "Buff a mouseover ally or target. Hold Alt to buff yourself." },
		{ "Supplies", "Food or Water", "Conjure Water", "/cast [mod:shift] Conjure Food; Conjure Water", "Conjure water with a normal press. Hold Shift to conjure food.", "Conjure Food" },
		{ "Fire", "MO Scorch", "Scorch", "enemy", "Use Scorch on a hostile mouseover or your target to apply its effect without switching targets." },
	} },
	{ "PALADIN", "Paladin", "Spell_Holy_HolyBolt", {
		{ "Retribution", "Holy Strike", "Holy Strike", "melee", "Start swinging and use Holy Strike on your current enemy." },
		{ "Retribution", "MO Judgement", "Judgement", "enemy", "Judge a mouseover enemy or your target with the active Seal." },
		{ "Protection", "Fury Taunt", "Seal of Fury", "/cast [mod:shift] Seal of Fury; [@mouseover,harm,nodead][harm,nodead] Judgement", "Hold Shift to apply Seal of Fury. With it active, press normally to taunt using Judgement.", "Judgement" },
		{ "Protection", "Guard or R Fury", "Holy Shield", "/cast [mod:shift] Righteous Fury; Holy Shield", "Use Holy Shield with a shield equipped. Hold Shift to apply Righteous Fury.", "Righteous Fury" },
		{ "Healing", "MO Holy Light", "Holy Light", "heal", "Heal a mouseover ally or target. Hold Alt to force a self-heal." },
		{ "Healing", "MO Flash Light", "Flash of Light", "heal", "Use a fast heal on a living mouseover ally. Hold Alt to heal yourself." },
		{ "Healing", "Shock Flex", "Holy Shock", "/cast [mod:alt,@player][@mouseover,help,nodead][help,nodead][harm,nodead][@player] Holy Shock", "Heal a living ally or damage your enemy target. Hold Alt for a self-heal." },
		{ "Emergency", "MO Lay on Hands", "Lay on Hands", "heal", "Use your emergency heal on a mouseover ally or target. Hold Alt to heal yourself." },
		{ "Dispel", "MO Cleanse", "Cleanse", "heal", "Cleanse a living mouseover ally or target. Hold Alt to cleanse yourself." },
		{ "Support", "MO Freedom", "Blessing of Freedom", "heal", "Free a living mouseover ally or your target from movement effects. Hold Alt to free yourself." },
		{ "Defense", "Bubble Toggle", "Divine Shield", "/cancelaura [mod:shift] Divine Shield\n/stopmacro [mod:shift]\n/stopcasting\n/cast Divine Shield", "Activate Divine Shield immediately. Hold Shift to drop it deliberately." },
		{ "Recovery", "MO Redemption", "Redemption", "revive", "Resurrect a dead ally under the mouse or your target outside combat." },
		{ "Dispel", "MO Purify", "Purify", "heal", "Remove poison or disease on your mouseover ally before you have Cleanse. Hold Alt to purify yourself." },
	} },
	{ "PRIEST", "Priest", "Spell_Holy_Renew", {
		{ "Healing", "MO Lesser Heal", "Lesser Heal", "heal", "Leveling heal for a friendly mouseover or target. Hold Alt to heal yourself." },
		{ "Healing", "MO Flash Heal", "Flash Heal", "heal", "Heal an ally under the mouse without losing your target. Hold Alt for an emergency self-heal." },
		{ "Healing", "MO Renew", "Renew", "heal", "Apply Renew to a mouseover ally or target. Hold Alt to renew yourself." },
		{ "Discipline", "MO Shield", "Power Word: Shield", "heal", "Shield a living ally under your mouse or your target. Hold Alt to shield yourself." },
		{ "Discipline", "Penance Flex", "Penance", "/stopmacro [channeling]\n/cast [mod:alt,@player][@mouseover,help,nodead][help,nodead][harm,nodead][@player] Penance", "Heal a mouseover ally or target, or attack your hostile target. Hold Alt to heal yourself." },
		{ "Dispel", "Dispel Flex", "Dispel Magic", "/cast [mod:alt,@player][@mouseover,help,nodead][@mouseover,harm,nodead][help,nodead][harm,nodead][@player] Dispel Magic", "Dispel a living mouseover ally or enemy, then your target. Hold Alt to dispel yourself." },
		{ "Shadow", "MO Shadow Pain", "Shadow Word: Pain", "enemy", "Apply your damage-over-time spell to a hostile mouseover or target." },
		{ "Shadow", "Channel Flay", "Mind Flay", "/cast [nochanneling,@mouseover,harm,nodead][nochanneling,harm,nodead] Mind Flay", "Channel Mind Flay on mouseover or target without restarting a channel on repeated presses." },
		{ "Control", "Focus Shackle", "Shackle Undead", "focus", "Shackle a hostile undead mouseover or target. Hold Shift to use your focus." },
		{ "Interrupt", "Focus Silence", "Silence", "interrupt", "Stop casting and silence a hostile mouseover or target. Hold Shift for focus. Requires the Shadow talent." },
		{ "Support", "MO Fortitude", "Power Word: Fortitude", "heal", "Buff a living mouseover ally or target. Hold Alt to buff yourself." },
		{ "Recovery", "MO Resurrect", "Resurrection", "revive", "Resurrect a dead ally under your cursor or your target outside combat." },
		{ "Control", "Panic Scream", "Psychic Scream", "/stopcasting\n/cast Psychic Scream", "Cancel your current cast and use Psychic Scream on enemies around you." },
	} },
	{ "ROGUE", "Rogue", "Ability_Stealth", {
		{ "Combat", "Sinister Attack", "Sinister Strike", "melee", "Start swinging at your current enemy and use Sinister Strike." },
		{ "Finishers", "Eviscerate", "Eviscerate", "melee", "Keep auto-attacks going and spend combo points on your current target." },
		{ "Interrupt", "Focus Kick", "Kick", "focus", "Kick a hostile mouseover or target. Hold Shift to kick focus without retargeting." },
		{ "Control", "Focus Blind", "Blind", "focus", "Blind a hostile mouseover or target. Hold Shift to blind focus. Watch for damage that breaks control." },
		{ "Control", "MO Gouge", "Gouge", "enemy", "Incapacitate a hostile mouseover or target. Face the target and avoid breaking Gouge with damage." },
		{ "Stealth", "Stealth Lock", "Stealth", "/cast [nocombat] !Stealth", "Enter Stealth out of combat. Repeated presses keep you hidden." },
		{ "Stealth", "MO Sap", "Sap", "/cast [stealth,@mouseover,harm,nodead][stealth,harm,nodead] Sap", "Sap a valid hostile mouseover or your target while stealthed." },
		{ "Stealth", "Garrote Open", "Garrote", "/cast [stealth,harm,nodead] Garrote", "Open with Garrote from Stealth on your current enemy. Observe its weapon and positioning rules." },
		{ "Stealth", "Pick Pocket MO", "Pick Pocket", "/cast [stealth,@mouseover,harm,nodead][stealth,harm,nodead] Pick Pocket", "Pickpocket a valid mouseover or target while stealthed." },
		{ "Defense", "Vanish Safe", "Vanish", "/stopattack\n/cast Vanish", "Stop swinging before Vanish so you can reposition or set up a new opener." },
		{ "Defense", "Sprint or Evade", "Sprint", "/cast [mod:shift] Evasion; Sprint", "Press to Sprint. Hold Shift to use Evasion when facing melee pressure.", "Evasion" },
		{ "Utility", "Cursor Distract", "Distract", "/cast [@cursor] Distract", "Place Distract at your cursor to turn an unengaged patrol." },
		{ "Stealth", "MO Cheap Shot", "Cheap Shot", "/cast [@mouseover,stealth,harm,nodead][stealth,harm,nodead] Cheap Shot", "Stun a living hostile mouseover or target as your opener from Stealth." },
	} },
	{ "SHAMAN", "Shaman", "Spell_Nature_Lightning", {
		{ "Elemental", "MO Flame Shock", "Flame Shock", "enemy", "Apply Flame Shock to a hostile mouseover or target." },
		{ "Interrupt", "Focus EarthShock", "Earth Shock", "interrupt", "Stop your cast and interrupt with Earth Shock. Hold Shift to interrupt focus." },
		{ "Dispel", "MO Purge", "Purge", "enemy", "Strip a buff from a hostile mouseover or your current target." },
		{ "Enhancement", "Stormstrike", "Stormstrike", "melee", "Start your weapon swings and use Stormstrike on your current enemy." },
		{ "Restoration", "MO Healing Wave", "Healing Wave", "heal", "Heal a mouseover ally or target. Hold Alt to heal yourself." },
		{ "Restoration", "MO Lesser Wave", "Lesser Healing Wave", "heal", "Use the faster heal on a living mouseover ally or target. Alt forces self-cast." },
		{ "Restoration", "MO Chain Heal", "Chain Heal", "heal", "Start Chain Heal on an ally under your cursor or target. Hold Alt to start the chain on yourself." },
		{ "Dispel", "Poison / Disease", "Cure Poison", "/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@player] Cure Disease; [@mouseover,help,nodead][help,nodead][@player] Cure Poison", "Cure poison on a mouseover ally, target, or yourself. Hold Shift to cure disease.", "Cure Disease" },
		{ "Totems", "Totem Loadout", "Call of the Elements", "direct", "Deploy the loadout assigned to Call of the Elements on your totem bar." },
		{ "Totems", "Move Totems", "Totemic Call", "direct", "Relocate your active totems with Forever's Totemic Call." },
		{ "Movement", "Wolf Travel", "Ghost Wolf", "/cast [outdoors] !Ghost Wolf", "Enter Ghost Wolf outdoors. Repeated presses keep the form active." },
		{ "Recovery", "MO Ancestral", "Ancestral Spirit", "revive", "Resurrect a dead ally under your cursor or target when out of combat." },
		{ "Elemental", "MO Lightning", "Lightning Bolt", "enemy", "Cast Lightning Bolt at your mouseover or current enemy. Useful for ranged pulls." },
	} },
	{ "WARLOCK", "Warlock", "Spell_Shadow_ShadowBolt", {
		{ "Destruction", "MO Shadow Bolt", "Shadow Bolt", "enemy", "Cast Shadow Bolt on the hostile mouseover or your target." },
		{ "Destruction", "MO Immolate", "Immolate", "enemy", "Apply Immolate to a hostile mouseover or your target." },
		{ "Affliction", "MO Corruption", "Corruption", "enemy", "Spread Corruption to a hostile mouseover or apply it to your current target." },
		{ "Affliction", "MO Bane of Agony", "Bane of Agony", "enemy", "Apply Forever's damaging Bane to a hostile mouseover or target." },
		{ "Affliction", "Channel Life", "Drain Life", "/cast [nochanneling,@mouseover,harm,nodead][nochanneling,harm,nodead] Drain Life", "Drain a hostile mouseover or target without restarting an active channel on repeated presses." },
		{ "Affliction", "Life Tap", "Life Tap", "direct", "Trade health for mana with a dedicated button so you decide when to tap." },
		{ "Control", "Focus Fear", "Fear", "focus", "Fear a hostile mouseover or target. Hold Shift to fear focus without losing your target." },
		{ "Control", "Focus Banish", "Banish", "focus", "Banish a valid demon or elemental mouseover or target. Hold Shift to use focus." },
		{ "Pet", "Demon Engage", "Summon Imp", "/petfollow [mod:shift,pet]\n/petattack [nomod:shift,pet,@mouseover,harm,nodead][nomod:shift,pet,harm,nodead]", "Send your active demon at a hostile mouseover or target. Hold Shift to call it back." },
		{ "Pet", "Felhunter Lock", "Summon Felhunter", "/cast [pet:Felhunter,mod:shift,@focus,harm,nodead][pet:Felhunter,nomod:shift,@mouseover,harm,nodead][pet:Felhunter,nomod:shift,harm,nodead] Spell Lock", "Interrupt with an active Felhunter. Hold Shift to use focus. Requires the pet's Spell Lock ability." },
		{ "Supplies", "Make or HS", "Create Healthstone", "/cast [mod:shift] Create Healthstone\n/use [nomod:shift] item:5512\n/use [nomod:shift] item:5511\n/use [nomod:shift] item:5509\n/use [nomod:shift] item:5510\n/use [nomod:shift] item:9421", "Hold Shift to make a Healthstone. Edit the /use line to the exact stone in your bags if needed." },
		{ "Support", "MO Soulstone", "Create Soulstone", "/cast [mod:shift] Create Soulstone\n/use [nomod:shift,@mouseover,help,nodead][nomod:shift,help,nodead][nomod:shift,@player] Minor Soulstone", "Hold Shift to make a Soulstone. Use the stone on an ally or yourself. Adjust the item name to match your stone." },
		{ "Pet", "Channel Funnel", "Health Funnel", "/cast [@pet,nochanneling,exists,nodead] Health Funnel", "Heal your living demon without restarting an active channel on repeat presses." },
	} },
	{ "WARRIOR", "Warrior", "Ability_Warrior_Charge", {
		{ "Arms", "Rend on Target", "Rend", "melee", "Start swinging and use Rend on your current enemy." },
		{ "Arms", "Mortal Strike", "Mortal Strike", "melee", "Start swinging and use Mortal Strike when available. Requires the Arms talent." },
		{ "Fury", "Bloodthirst", "Bloodthirst", "melee", "Start swinging and use Bloodthirst. Requires the Fury talent." },
		{ "Movement", "Charge Intercept", "Charge", "/cast [combat,harm,nodead] Intercept; [nocombat,harm,nodead] Charge", "Charge outside combat, or Intercept in combat. Use the stance required by each ability.", "Intercept" },
		{ "Interrupt", "Focus Pummel", "Pummel", "focus", "Pummel a mouseover or target in the required stance. Hold Shift to interrupt focus." },
		{ "Interrupt", "Focus ShieldBash", "Shield Bash", "focus", "Interrupt a hostile mouseover or target with a shield equipped. Hold Shift to use focus." },
		{ "Protection", "MO Taunt", "Taunt", "enemy", "Taunt a hostile mouseover or your current target in Defensive Stance." },
		{ "Protection", "MO Sunder", "Sunder Armor", "enemy", "Apply Sunder Armor to a mouseover or current enemy without starting an extra attack." },
		{ "Protection", "Block or Wall", "Shield Block", "/cast [mod:shift] Shield Wall; Shield Block", "Use Shield Block normally. Hold Shift for Shield Wall. Requires a shield and the appropriate stance.", "Shield Wall" },
		{ "Control", "MO Hamstring", "Hamstring", "enemy", "Slow a hostile mouseover or target in the appropriate stance." },
		{ "Finishers", "Execute Attack", "Execute", "melee", "Start swinging and attempt Execute. WoW handles the spell's health requirement." },
		{ "Utility", "Stance Pair", "Defensive Stance", "/cast [mod:shift] Berserker Stance; Defensive Stance", "Switch to Defensive Stance normally. Hold Shift to switch to Berserker Stance.", "Berserker Stance" },
		{ "Protection", "MO Mocking Blow", "Mocking Blow", "enemy", "Use Mocking Blow to draw a hostile mouseover or target's attention. Requires Battle Stance." },
		{ "Control", "Focus Disarm", "Disarm", "focus", "Disarm a mouseover or target. Hold Shift to disarm your focus from Defensive Stance." },
	} },
}

MV.CLASS_MACRO_PACKS = {}
local presetsByClass = {}
for _, pack in ipairs(packs) do
	local token, class, icon, presets = unpack(pack)
	local classEntries = {}
	icon = "Interface\\Icons\\" .. icon
	local classPack = { id = token, key = token, label = class, icon = icon, presets = classEntries }
	presetsByClass[token] = classPack
	MV.CLASS_MACRO_PACKS[#MV.CLASS_MACRO_PACKS + 1] = classPack
	for _, preset in ipairs(presets) do
		local role, label, spell, pattern, desc, extra = unpack(preset)
		local key = token .. ":" .. label
		local line = modifiers[pattern]
		local artwork = spellIcons[spell] or roleIcons[role]
		local item = {
			id = key, key = key, label = label, group = role, class = class, classToken = token,
			icon = artwork and "Interface\\Icons\\" .. artwork or icon, spell = spell, extraSpell = extra,
			desc = desc, controls = controls[pattern],
			body = "#showtooltip " .. spell .. "\n" .. (line and line:format(spell) or pattern),
		}
		classEntries[#classEntries + 1] = item
	end
end

function MV:PlayerClassMacroPack()
	if type(UnitClass) ~= "function" then return nil end
	local _, class = UnitClass("player")
	return presetsByClass[class]
end
