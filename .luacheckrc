-- Luacheck configuration (static analysis of the Lua code, run by the CI).
-- https://luacheck.readthedocs.io/en/stable/config.html
std = "lua51" -- the Lua version of WoW
codes = true  -- warning codes in the output (W211...), for the CI annotations
max_line_length = 120

-- The addon: the game's API, read-only, plus the globals WoW requires it to create.
files["Instinct/"] = {
    globals = {
        "InstinctDB",                                         -- saved variables (Instinct.toc)
        "SLASH_INSTINCT1", "SLASH_INSTINCT2", "SlashCmdList", -- the /inst command
        "Instinct_OnAddonCompartmentClick",                   -- the minimap's addons menu (Instinct.toc)
    },
    read_globals = {
        -- Game functions
        "CreateFrame", "GetTime", "GetLocale", "issecretvalue", "CopyTable", "InCombatLockdown",
        "GetCVarBool", "SetCVar", "PlaySound", "SetPortraitTexture", "GetRaidTargetIndex",
        "UnitClass", "UnitClassBase", "UnitClassification", "UnitExists", "UnitIsBossMob", "UnitIsDead", "UnitIsTapDenied", "UnitReaction",
        "UnitIsDeadOrGhost", "UnitIsVisible", "UnitInRaid", "IsInRaid", "GetRaidRosterInfo",
        "UnitGroupRolesAssigned", "GetPartyAssignment", "GetNumGroupMembers", "UnitIsGroupLeader", "GetReadyCheckStatus",
        "UnitIsConnected", "UnitIsGhost", "UnitInRange", "UnitThreatSituation", "GetThreatStatusColor", "GetClassAtlas", "UnitPhaseReason",
        "UnitInOtherParty", "UnitHasIncomingResurrection", "C_IncomingSummon", "UnitIsPVP", "UnitIsPVPFreeForAll",
        "UnitFactionGroup", "UnitGetIncomingHeals", "UnitGetTotalAbsorbs", "UnitGetTotalHealAbsorbs",
        "UnitHealth", "UnitHealthMax", "UnitHealthPercent", "UnitName", "UnitEffectiveLevel", "UnitCanAttack", "UnitIsUnit", "UnitIsPlayer",
        "UnitCastingInfo", "UnitChannelInfo",
        "RegisterUnitWatch", "UnregisterUnitWatch", "UnitAffectingCombat", "UnitDetailedThreatSituation", "tDeleteItem",
        "HasPetUI", "C_PetInfo", "IsResting", "GetMaxPlayerLevel", "hooksecurefunc",
        "UnitPower", "UnitPowerMax", "UnitPowerPercent", "UnitPowerType", "GetComboPoints",
        "C_AddOns", "C_ClassColor", "C_CurveUtil", "C_EditMode", "C_Secrets", "C_Spell", "C_SpellBook", "C_StringUtil", "C_Texture",
        "C_Timer", "C_UnitAuras", "C_DurationUtil", "C_PlayerInfo", "C_Item", "C_Container", "GetInventoryItemID",
        "INVSLOT_FIRST_EQUIPPED", "INVSLOT_LAST_EQUIPPED", "BACKPACK_CONTAINER", "NUM_BAG_SLOTS",
        "Enum", "CurveConstants", "SOUNDKIT",
        -- Interface
        "UIParent", "NumberFont_Outline_Med", "CreateColor", "PowerBarColor", "EventRegistry", "AuraContainerInbound", "AnchorUtil",
        "GetDifficultyColor", "PlayerFrame", "PlayerCastingBarFrame", "PlayerBottomManagedFrameContainer", "UnitFrame_OnEnter", "UnitFrame_OnLeave", "GameTooltip", "RAID_CLASS_COLORS", "PLAYER_OFFLINE", "DEAD",
        "PERSONAL_RESOURCE_DISPLAY_DEFAULT_HEALTH_COLOR", "DISPLAY_PERSONAL_RESOURCE", "UNIT_NAMEPLATES_SHOW_OFFSCREEN",
        "Settings", "CreateSettingsListSectionHeaderInitializer", "MinimalSliderWithSteppersMixin",
    },
}
-- Displayed strings: long lines.
files["Instinct/Locales/"] = { max_line_length = false }

-- Tests: long expected strings.
files["tests/"] = { max_line_length = false }
