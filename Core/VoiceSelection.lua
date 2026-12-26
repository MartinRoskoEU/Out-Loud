local AddonName, OutLoud = ...

local VoiceSelection = {}
OutLoud.VoiceSelection = VoiceSelection

VoiceSelection.AssignmentModes = {
    SINGLE = "single",
    RACE_GENDER = "raceGender",
}

-- Runtime UnitSex values, independent of generated model data.
VoiceSelection.Genders = {
    MALE = 2,
    FEMALE = 3,
}

-- Locale-stable playable race tokens, restricted to established Voice Families.
local playerRaceFamilies = {
    Human = "HUMAN",
    Orc = "ORC",
    Dwarf = "DWARF",
    NightElf = "NIGHT_ELF",
    Scourge = "UNDEAD",
    Tauren = "TAUREN",
    Gnome = "GNOME",
    Troll = "TROLL",
    BloodElf = "BLOOD_ELF",
    Draenei = "DRAENEI",
    Goblin = "GOBLIN",
}

local function GetGender(sex)
    if sex == VoiceSelection.Genders.MALE then
        return "MALE"
    elseif sex == VoiceSelection.Genders.FEMALE then
        return "FEMALE"
    end
end

function VoiceSelection:Initialize()
    if self.Frame then return end
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("VOICE_CHAT_TTS_VOICES_UPDATE")
    frame:SetScript("OnEvent", function()
        self:RefreshVoices()
    end)
    self.Frame = frame
end

function VoiceSelection:RefreshVoices()
    local voices = OutLoud.TTS:RefreshVoices()
    OutLoud.Database:RefreshVoiceAssignments()
    local page = OutLoud.UI.SettingsPage
    if page and page.VoiceOptions then
        page:RefreshVoiceOptions()
        page:RefreshVoiceAssignment()
    end
    return voices
end

-- Names are the only identity metadata exposed by the client. Never resolve
-- duplicate names by ID or list position: both can change after installation.
function VoiceSelection:GetVoiceID(name)
    if type(name) ~= "string" or name == "" then return nil end
    local found, matched
    for _, voice in ipairs(OutLoud.TTS:GetVoices()) do
        if voice.name == name then
            if matched then return nil end
            matched = true
            found = voice.voiceID
        end
    end
    if type(found) == "number" and found >= 0 and found % 1 == 0 then
        return found
    end
end

function VoiceSelection:GetVoiceName(voiceID)
    if type(voiceID) ~= "number" or voiceID < 0 or voiceID % 1 ~= 0 then return nil end
    for _, voice in ipairs(OutLoud.TTS:GetVoices()) do
        if voice.voiceID == voiceID and self:GetVoiceID(voice.name) == voiceID then
            return voice.name
        end
    end
end

function VoiceSelection:IsVoiceAvailable(voiceID)
    if type(voiceID) ~= "number" or voiceID < 0 or voiceID % 1 ~= 0 then
        return false
    end
    for _, voice in ipairs(OutLoud.TTS:GetVoices()) do
        if voice.voiceID == voiceID then return true end
    end
    return false
end

local function ResolveConfiguredVoice(info)
    if not info.gender then
        info.reason = "unknown-sex"
        return nil, info
    end

    info.voiceID = OutLoud.Database:GetVoice(info.family, info.sex)
    if info.voiceID == nil then
        info.reason = "voice-not-set"
    elseif not VoiceSelection:IsVoiceAvailable(info.voiceID) then
        info.reason = "voice-unavailable"
        return nil, info
    end
    return info.voiceID, info
end

function VoiceSelection:IsSingleVoiceMode()
    return OutLoud.Database:GetVoiceMode() == self.AssignmentModes.SINGLE
end

local function ResolveSingleVoice(info, narratorUnit)
    if OutLoud.Database:GetNarratorByGender() then
        info.sex = UnitSex(narratorUnit)
        info.gender = GetGender(info.sex)
        info.narratorSex = info.sex
        if not info.gender and narratorUnit ~= "player" and UnitExists("player") then
            info.narratorSex = UnitSex("player")
        end
        if not GetGender(info.narratorSex) then
            info.reason = "unknown-sex"
            return nil, info
        end
    end
    local voiceID = OutLoud.Database:GetSingleVoice(info.narratorSex)
    if voiceID == nil then
        info.reason = "single-voice-not-set"
        return nil, info
    end

    if VoiceSelection:IsVoiceAvailable(voiceID) then
        info.voiceID = voiceID
        return voiceID, info
    end
    info.reason = "single-voice-unavailable"
    return nil, info
end

function VoiceSelection:ResolvePlayer()
    local info = {}
    if not UnitExists("player") then
        info.reason = "unit-unavailable"
        return nil, info
    end

    info.name = UnitName("player")
    if self:IsSingleVoiceMode() then
        return ResolveSingleVoice(info, "player")
    end
    info.raceName, info.raceToken, info.raceID = UnitRace("player")
    info.sex = UnitSex("player")
    info.gender = GetGender(info.sex)

    local clientFamilies = OutLoud.Client and OutLoud.Client.PlayerRaceFamilies
    local familyKey = (clientFamilies and clientFamilies[info.raceToken]) or playerRaceFamilies[info.raceToken]
    info.family = familyKey and OutLoud.VoiceMappings.Families[familyKey]
    if not info.family then
        info.reason = "unknown-player-race"
        return nil, info
    end
    return ResolveConfiguredVoice(info)
end

function VoiceSelection:GetFamilies()
    local mappings = OutLoud.VoiceMappings
    local unique = {}

    for _, family in pairs(mappings.Families) do
        unique[family] = true
    end

    local families = {}

    for family in pairs(unique) do
        table.insert(families, family)
    end

    table.sort(families)

    return families
end

function VoiceSelection:GetFamilyName(family)
    local name = family:gsub("_", " "):lower()
    return (name:gsub("(%a)([%w]*)", function(first, rest)
        return first:upper() .. rest
    end))
end

function VoiceSelection:GetFamily(fileDataID)
    return OutLoud.VoiceMappings.Models[fileDataID]
end

-- The caller supplies a PlayerModel already loaded for this unit.
-- Returns the configured voice ID (or nil) and inspection details.
function VoiceSelection:Resolve(unit, model)
    local info = {}

    if not unit or not UnitExists(unit) then
        info.reason = "unit-unavailable"
        return nil, info
    end

    info.name = UnitName(unit)
    info.modelFileID = model and model:GetModelFileID()
    -- Single Voice displays the player portrait even when the NPC model is unavailable.
    if self:IsSingleVoiceMode() then
        return ResolveSingleVoice(info, unit)
    end
    info.sex = UnitSex(unit)
    info.gender = GetGender(info.sex)

    if not info.modelFileID or info.modelFileID == 0 then
        info.reason = "model-unavailable"
        return nil, info
    end

    info.family = self:GetFamily(info.modelFileID)

    if not info.family then
        info.reason = "unknown-model"
        return nil, info
    end

    return ResolveConfiguredVoice(info)
end
