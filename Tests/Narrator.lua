-- Run from the addon root with standalone Lua 5.1.
-- Isolated production saved-table/resolver logic and static UI/TOC checks only.
-- Supplied tables stand for separate saved files; no native persistence or UI is simulated.
local function Equal(actual, expected, message)
    assert(actual == expected, (message or "Mismatch") .. ": expected "
        .. tostring(expected) .. ", got " .. tostring(actual))
end
local function Read(path)
    local file = assert(io.open(path, "rb"))
    local source = file:read("*a"):gsub("\r\n", "\n")
    file:close()
    return source
end
local function Load(path, addon, environment)
    local chunk = assert(loadfile(path))
    setfenv(chunk, environment)
    chunk("OutLoud", addon)
end
local function Voice(name, id)
    return { name = name, voiceID = id }
end
local function EqualVoice(assignment, name, id, message)
    assert(type(assignment) == "table", message or "Expected a saved voice record")
    Equal(assignment.name, name, message)
    Equal(assignment.voiceID, id, message)
end
local globals = {
    OutLoudDB = { singleVoice = Voice("Microsoft David", 7), voiceMode = "single",
        voices = { UNDEAD = { [2] = Voice("Microsoft George", 31) } }, speechRate = 3 },
    OutLoudRetailDB = { singleVoice = Voice("Microsoft Mark", 8), voiceMode = "single",
        voices = { UNDEAD = { [2] = Voice("Microsoft George", 31) } }, speechRate = 4 },
}
for _, client in ipairs({ "Forever", "Retail" }) do
    local available = { Voice("Microsoft Hazel", 0), Voice("Microsoft David", 7), Voice("Microsoft Mark", 8),
        Voice("Microsoft Zira", 9), Voice("Microsoft Susan", 10), Voice("Microsoft George", 31),
        Voice("Microsoft Ryan", 99) }
    local saved = client == "Forever" and "OutLoudDB" or "OutLoudRetailDB"
    local characterSaved = client == "Forever" and "OutLoudCharacterDB" or "OutLoudRetailCharacterDB"
    local global = globals[saved]
    local character1, character2 = {}, {}
    local otherCharacterVoice = Voice("Microsoft George", 31)
    local otherCharacter = { singleVoice = otherCharacterVoice }
    local otherKey = client == "Forever" and "OutLoudRetailCharacterDB" or "OutLoudCharacterDB"
    local otherSaved = client == "Forever" and "OutLoudRetailDB" or "OutLoudDB"
    local otherGlobal = globals[otherSaved]
    local otherVoice, otherAssignment = otherGlobal.singleVoice, otherGlobal.singleVoiceAssignment
    local environment = setmetatable({
        UnitExists = function() return true end,
        UnitName = function() return "Supplied speaker" end,
        UnitSex = function() return 2 end,
        UnitRace = function() return "Human", "Human", 1 end,
    }, { __index = _G })
    environment._G = environment
    environment.OutLoudDB, environment.OutLoudRetailDB = globals.OutLoudDB, globals.OutLoudRetailDB
    environment[otherKey] = otherCharacter
    local function Open(character)
        environment[characterSaved] = character
        local addon = { TTS = { VoicesReady = true, GetVoices = function() return available end } }
        for _, path in ipairs({ "Clients/" .. client .. "/Config.lua",
            "Clients/" .. client .. "/VoiceMappings.lua", "Core/VoiceSelection.lua", "Core/Database.lua" }) do
            Load(path, addon, environment)
        end
        Equal(addon.Client.SavedVariables, saved)
        Equal(addon.Client.SavedVariablesPerCharacter, characterSaved)
        addon.Database:Initialize()
        Equal(addon.Database.DB, global, "Preserve the existing global table")
        Equal(addon.Database.CharacterDB, environment[characterSaved])
        return addon
    end
    local originalAssignment = global.singleVoice
    local originalGlobal = client == "Forever" and 7 or 8
    global.singleVoice = originalGlobal
    local legacyCharacter = { singleVoice = 31 }
    local legacyDB = Open(legacyCharacter).Database
    Equal(global.legacySingleVoiceID, originalGlobal, "Archive the numeric global narrator")
    Equal(global.singleVoice, nil, "Retire the numeric global narrator")
    Equal(legacyDB:GetSingleVoice(), nil, "Archived global narrator is inactive")
    Equal(legacyCharacter.legacySingleVoiceID, 31, "Archive the numeric character narrator")
    Equal(legacyCharacter.singleVoice, false, "Retired character narrator becomes explicit Not set")
    legacyDB:SetSingleVoice(originalGlobal)
    local addon = Open(character1)
    EqualVoice(global.singleVoice, originalAssignment.name, originalGlobal, "Reselection survives migration and reload")
    Equal(global.legacySingleVoiceID, originalGlobal, "Reselection keeps the archived ID")
    local db, selection = addon.Database, addon.VoiceSelection
    local assignments = db.SingleVoiceAssignments
    local selectedGlobal, familyTable = global.singleVoice, global.voices
    Equal(db:GetSingleVoiceAssignment(), assignments.ALL, "Existing users default to global assignment")
    Equal(db:GetSingleVoice(), originalGlobal)
    Equal(selection:ResolvePlayer(), originalGlobal, "Existing narrator stays active")
    Equal(db:HasCharacterSingleVoice(), false)
    Equal(next(character1), nil, "Initialization must not create a voice override")

    db:SetSingleVoiceAssignment(assignments.CHARACTER)
    for _ = 1, 2 do
        Equal(db:GetSingleVoice(), originalGlobal, "Inherit without writing")
        Equal(selection:ResolvePlayer(), originalGlobal)
        Equal(selection:Resolve("questnpc", { GetModelFileID = function() return 959310 end }), originalGlobal)
    end
    Equal(next(character1), nil, "Reads must not materialize inheritance")
    db:SetSingleVoice(9)
    EqualVoice(character1.singleVoice, "Microsoft Zira", 9)
    local selectedCharacter = character1.singleVoice
    Equal(global.singleVoice, selectedGlobal, "Character edit cannot write global voice")
    Equal(selection:ResolvePlayer(), 9)
    db:SetSingleVoiceAssignment(assignments.ALL)
    Equal(db:GetSingleVoice(), originalGlobal, "Global mode displays the global voice")
    Equal(character1.singleVoice, selectedCharacter, "Mode switching retains override")
    db:SetSingleVoice(10)
    EqualVoice(global.singleVoice, "Microsoft Susan", 10)
    Equal(character1.singleVoice, selectedCharacter)
    db:SetSingleVoiceAssignment(assignments.CHARACTER)
    Equal(db:GetSingleVoice(), 9, "Switching back restores the override")

    local second = Open(character2)
    Equal(second.Database:GetSingleVoice(), 10, "Another character inherits the updated global voice")
    Equal(next(character2), nil, "Opening another character creates no override")
    Equal(character1.singleVoice, selectedCharacter, "Characters are isolated")
    second.Database:SetSingleVoice(0)
    Equal(second.Database:HasCharacterSingleVoice(), true, "Voice zero is an override")
    Equal(second.VoiceSelection:ResolvePlayer(), 0)
    EqualVoice(character2.singleVoice, "Microsoft Hazel", 0)
    Equal(character1.singleVoice, selectedCharacter)

    -- Reload production modules with the same supplied saved tables.
    local reloaded = Open(character1)
    db, selection = reloaded.Database, reloaded.VoiceSelection
    Equal(db:GetSingleVoiceAssignment(), assignments.CHARACTER, "Assignment survives module reload")
    Equal(db:GetSingleVoice(), 9, "Character selection survives module reload")
    EqualVoice(global.singleVoice, "Microsoft Susan", 10, "Global selection survives module reload")
    db:ResetCharacterSingleVoice()
    Equal(character1.singleVoice, nil)
    Equal(db:HasCharacterSingleVoice(), false)
    Equal(db:GetSingleVoice(), 10, "Reset restores inheritance")
    local resetReload = Open(character1)
    Equal(resetReload.Database:HasCharacterSingleVoice(), false, "Reset survives module reload")
    Equal(resetReload.Database:GetSingleVoice(), 10)
    EqualVoice(character2.singleVoice, "Microsoft Hazel", 0, "Reset affects only this character")
    db:SetSingleVoiceAssignment(assignments.ALL)
    db:SetSingleVoice(originalGlobal)
    db:SetSingleVoiceAssignment(assignments.CHARACTER)
    Equal(db:GetSingleVoice(), originalGlobal, "Reset inherits later global edits")
    Equal(character1.singleVoice, nil)
    db:SetSingleVoice(originalGlobal)
    Equal(db:HasCharacterSingleVoice(), true, "Selecting the global value still creates an explicit override")
    db:SetSingleVoiceAssignment(assignments.ALL)
    db:SetSingleVoice(10)
    db:SetSingleVoiceAssignment(assignments.CHARACTER)
    Equal(db:GetSingleVoice(), originalGlobal, "Equal-valued overrides are not dynamic inheritance")
    db:SetSingleVoice(nil)
    Equal(character1.singleVoice, false, "Not set is an explicit character override")
    Equal(db:HasCharacterSingleVoice(), true)
    Equal(db:GetSingleVoice(), nil, "Explicit Not set suppresses inheritance")
    Equal(Open(character1).Database:GetSingleVoice(), nil, "Explicit Not set survives reload")
    db:ResetCharacterSingleVoice()
    Equal(db:GetSingleVoice(), 10, "Reset restores inheritance after explicit Not set")
    db:SetSingleVoice(99)
    EqualVoice(character1.singleVoice, "Microsoft Ryan", 99)
    Equal(db:GetSingleVoice(), 99)
    table.remove(available)
    local voice, info = selection:ResolvePlayer()
    Equal(voice, nil)
    Equal(info.reason, "single-voice-not-set", "Missing voice clears the override without inheriting")
    Equal(character1.singleVoice, false)

    db:SetVoiceMode("raceGender")
    Equal(selection:Resolve("questnpc", { GetModelFileID = function() return 959310 end }), 31,
        "Multiple Voices ignores narrator assignment")
    Equal(global.voices, familyTable, "Family settings are preserved")
    Equal(global.speechRate, client == "Forever" and 3 or 4)
    Equal(environment[otherKey], otherCharacter, "Other client character storage is untouched")
    Equal(otherCharacter.singleVoice, otherCharacterVoice)
    Equal(environment[otherSaved], otherGlobal, "Other client's global table is untouched")
    Equal(otherGlobal.singleVoice, otherVoice)
    Equal(otherGlobal.singleVoiceAssignment, otherAssignment)
    db:SetSingleVoiceAssignment("invalid")
    Equal(db:GetSingleVoiceAssignment(), assignments.ALL)
    Equal(character1.singleVoice, false, "Normalization retains explicit Not set")
    db:SetSingleVoiceAssignment(assignments.CHARACTER)
    local final = Open(character1)
    Equal(final.Database:GetSingleVoice(), nil)
    Equal(final.Database:HasCharacterSingleVoice(), true)
    Equal(final.Database:GetVoiceMode(), "raceGender")
    EqualVoice(final.Database.DB.singleVoice, "Microsoft Susan", 10)
    -- Missing saved files receive an empty character table, never a copy of global settings.
    local fresh = Open(nil)
    Equal(fresh.Database:HasCharacterSingleVoice(), false)
    Equal(fresh.Database:GetSingleVoice(), 10)
    Equal(next(fresh.Database.CharacterDB), nil)
    fresh.Database:SetSingleVoiceAssignment(assignments.ALL)
    fresh.Database:SetSingleVoice(nil)
    Equal(global.singleVoice, nil, "Global Not set clears the saved assignment")
    Equal(fresh.Database:GetSingleVoice(), nil)
    fresh.Database:SetSingleVoice(10)

    local toc = Read(client == "Forever" and "OutLoud_Forever.toc" or "OutLoud_Mainline.toc")
    assert(toc:find("## SavedVariables: " .. saved .. "\n", 1, true))
    assert(toc:find("## SavedVariablesPerCharacter: " .. characterSaved .. "\n", 1, true))
end
EqualVoice(globals.OutLoudDB.singleVoice, "Microsoft Susan", 10)
EqualVoice(globals.OutLoudRetailDB.singleVoice, "Microsoft Susan", 10)
local ui = Read("UI/SettingsPage.lua")
local section = assert(ui:match("function SettingsPage:CreateVoiceAssignmentSection%(%)\n(.-)\nfunction SettingsPage:RefreshVoiceAssignment"))
local _, dropdowns = section:gsub("ComboBox:New%(", "")
Equal(dropdowns, 1, "Reuse one narrator dropdown")
for _, label in ipairs({ '"Voice Assignment"', '"All Characters"', '"Per Character"', '"Reset to Global"' }) do
    assert(section:find(label, 1, true), "Required settings label: " .. label)
end
for _, setter in ipairs({ "SetSingleVoiceAssignment(assignment)", "SetSingleVoice(voiceID)", "ResetCharacterSingleVoice()" }) do
    local _, setterEnd = section:find(setter, 1, true)
    assert(setterEnd and section:sub(setterEnd + 1):match("^%s+self:RefreshVoiceAssignment%(%)"),
        "Immediately refresh after " .. setter)
end
assert(ui:find("return OutLoud.Database:GetSingleVoice()", 1, true), "Dropdown reads the effective narrator")
assert(ui:find("SetEnabled(single and character and OutLoud.Database:HasCharacterSingleVoice())", 1, true),
    "Reset is enabled only for an active character override")
print("PASS: narrator inheritance, overrides/reset, switching, saved-table reloads, character/client isolation, resolver and static UI/TOC checks")
