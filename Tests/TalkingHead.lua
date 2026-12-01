-- Run from the addon root with standalone Lua 5.1.
-- Source contracts and slot ownership with call recorders. No native model loads.
local function Read(path)
    local file = assert(io.open(path, "rb"))
    local source = file:read("*a"):gsub("\r\n", "\n")
    file:close()
    return source
end

local head = Read("UI/TalkingHead.lua")
local narration = Read("Core/Narration.lua")
local tts = Read("Core/TTS.lua")
local xml = Read("UI/TalkingHead.xml")
assert(head:find('self:SetDisplayedText(OutLoud.TTS:BuildSpeechChunks(text or "")[1] or "")', 1, true),
    "Prepare the same initial chunk as streaming")
assert(tts:find("local sentences = self:BuildSpeechChunks(text)", 1, true),
    "Build final chunks before allocating playback indexes")
local capture = assert(head:match("function TalkingHead:PreparePortrait%(unit%)(.-)function TalkingHead:ConfirmPortrait"))
assert(capture:find("pcall(slot.model.SetUnit, slot.model, unit)", 1, true), "Bind the original NPC during capture")
local promotion = assert(head:match("function TalkingHead:ShowPortrait%(speaker%)(.-)function TalkingHead:SetScrollInteractionEnabled"))
assert(promotion:find('if speaker.unit == "player" then model:SetUnit("player") end', 1, true))
assert(not promotion:find("UnitExists", 1, true) and not promotion:find("UnitName", 1, true),
    "Promotion cannot resolve the current NPC token")
local _, unitCalls = head:gsub("[.:]SetUnit", "")
assert(unitCalls == 2, "Only capture binds an NPC, and opening can still bind the player")
for _, removed in ipairs({ "SetModel(", "UnitGUID", "speaker.guid", "OnModelLoaded",
    "TraceRetailPortrait", "LoadSpeakerModel", "Client.ID" }) do
    assert(not head:find(removed, 1, true), "Keep portrait rendering independent of " .. removed)
end
assert(promotion:find("if model.SetPortraitZoom then model:SetPortraitZoom(1) end", 1, true),
    "Keep existing portrait zoom")
assert(xml:find('<Size x="115" y="115" />', 1, true))
assert(xml:find('<Anchor point="TOPLEFT" x="21" y="-21" />', 1, true))
assert(xml:find('<Alpha childKey="Model" duration="0.428571"', 1, true))
assert(xml:find('<Alpha childKey="Model" startDelay="0" duration="0.5"', 1, true))
local rootShow = assert(head:find("self.Frame:Show()", 1, true))
local promote = assert(head:find("pcall(self.ShowPortrait, self, speaker)", rootShow, true))
local animations = assert(head:find("for _, group in ipairs(self.FadeInGroups) do", promote, true))
assert(head:find("onOpening(transition)", animations, true),
    "Promote before animating and submitting, without a model-load callback")
assert(head:find("self:ParkPortrait()\n        self.Frame:Hide()", 1, true),
    "Preserve the visible slot for the full exit")
for _, removed in ipairs({ "UnitGUID", "speaker.guid" }) do
    assert(not narration:find(removed, 1, true), "No GUID dependency: " .. removed)
end
assert(narration:find("modelFileID = modelFileID, portrait = portrait,", 1, true), "Retain NPC model metadata and receipt")
assert(narration:find("self:Submit(request, transition)", 1, true), "Retain opening submission")

-- Inspection keeps its separate SetUnit responsibility for voice resolution.
local inspection = Read("Core/NPCInspection.lua")
assert(inspection:find("model:ClearModel()\n    model:SetUnit(unit)", 1, true),
    "Keep the separate inspection path")
for _, client in ipairs({ { "Forever", "Forever" }, { "Mainline", "Retail" } }) do
    local toc = Read("OutLoud_" .. client[1] .. ".toc"):gsub("\\", "/")
    assert(toc:find("UI/TalkingHead.lua", 1, true), "Each client loads the shared portrait")
    assert(toc:find("Clients/" .. client[2] .. "/VoiceMappings.lua", 1, true),
        "Keep each client's voice catalog")
end

local suppliedUnit = "questnpc"
local environment = setmetatable({
    UIParent = {},
    UnitExists = function(unit) return unit == suppliedUnit end,
    UnitName = function() return "Supplied speaker" end,
    UnitFactionGroup = function() return "Alliance" end,
}, { __index = _G })
local addon = { UI = {} }
local chunk = assert(loadfile("UI/TalkingHead.lua"))
setfenv(chunk, environment)
chunk("OutLoud", addon)
local talkingHead = addon.UI.TalkingHead
function talkingHead:Initialize() end
talkingHead.Portrait = {
    GetFrameLevel = function() return 1 end,
    Show = function(self) self.shown = true end,
    Hide = function(self) self.shown = false end,
}
local function Slot()
    local model = { bindings = 0, clears = 0 }
    function model:ClearModel() self.clears = self.clears + 1 end
    function model:SetUnit() self.bindings = self.bindings + 1 end
    function model:GetModelFileID() return self.suppliedID end
    function model:SetParent(parent) self.parent = parent end
    function model:SetAlpha(alpha) self.alpha = alpha end
    function model:SetFrameLevel() end
    function model:SetAnimation() end
    return { model = model }
end
local first, second = Slot(), Slot()
talkingHead.PortraitSlots = { first, second }
first.model.suppliedID = 42
local outgoing = talkingHead:PreparePortrait("questnpc")
assert(outgoing.name == "Supplied speaker" and outgoing.modelFileID == 42)
assert(talkingHead:ConfirmPortrait(outgoing, { name = outgoing.name, modelFileID = 84 }) == nil)
assert(talkingHead:ConfirmPortrait(outgoing, { name = "Different speaker", modelFileID = 42 }) == nil)
assert(talkingHead:ConfirmPortrait(outgoing, { name = outgoing.name, modelFileID = 42 }) == outgoing)
talkingHead:ShowPortrait(outgoing)
assert(talkingHead.ActivePortrait == nil, "A speaker must carry its specific portrait receipt")
talkingHead:ShowPortrait({ unit = "questnpc", portrait = outgoing })
assert(talkingHead.ActivePortrait == first and first.model.bindings == 1)

suppliedUnit = "npc"
second.model.suppliedID = 84
local obsolete = talkingHead:PreparePortrait("npc")
local incoming = talkingHead:PreparePortrait("npc")
talkingHead:ReleaseDialoguePortrait(obsolete)
assert(second.portrait == incoming, "Releasing an old receipt cannot clear a reused slot")
talkingHead:ReleaseDialoguePortrait(outgoing)
assert(first.model.clears == 1, "The outgoing slot is preserved throughout the exit")
talkingHead:ParkPortrait()
assert(first.model.clears == 2 and first.model.parent == environment.UIParent)
suppliedUnit = nil
talkingHead:ShowPortrait({ unit = "npc", portrait = obsolete })
assert(not talkingHead.Portrait.shown and talkingHead.ActivePortrait == nil)
second.model.suppliedID = 42
talkingHead:ShowPortrait({ unit = "npc", portrait = incoming })
assert(not talkingHead.Portrait.shown, "A different model ID cannot be promoted")
second.model.suppliedID = 84
talkingHead:ShowPortrait({ unit = "npc", portrait = incoming })
assert(talkingHead.ActivePortrait == second and second.model.bindings == 2,
    "Promotion reuses the accepted slot without reading or rebinding the absent unit")
talkingHead:ReleaseDialoguePortrait(incoming)
assert(talkingHead.LatestPortrait == incoming, "The active slot is retained until exit")
talkingHead:ParkPortrait()
assert(second.portrait == nil and talkingHead.LatestPortrait == nil,
    "Releasing the newest slot drops its last ownership reference")

print("PASS: shared portrait source contracts and slot ownership; native integration not exercised")
