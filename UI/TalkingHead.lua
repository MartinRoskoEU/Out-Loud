local AddonName, OutLoud = ...

local TalkingHead = { State = "Closed", IsLoading = false, Presentations = {} }
OutLoud.UI.TalkingHead = TalkingHead

local INITIAL_SCROLL_DELAY = 10
local SCROLL_PAUSE = 10
local SCROLL_SPEED = 18 -- UI pixels per second, independent of speech duration.
local SCROLL_PAGE_FACTOR = 1.0
local MANUAL_SCROLL_STEP = 24
local TEXT_TOP_OFFSET = 6 -- Space between the speaker name and the text viewport's top.
-- The visible parchment starts 14 units inside the atlas's translucent edge.
local PARCHMENT_EDGE_INSET = 14
local PORTRAIT_VIEWPORT_INSET = 28
local TEXT_ONLY_CONTENT_PADDING = 20
local MINIMAL_SCROLLBAR_WIDTH = 8

local function CanAutoScroll(self)
    return self.PlaybackActive and not self.ManualScrollPaused and not self.PendingSentence
        and self.State == "Opened" and self.Frame:IsShown()
end

local function AtlasOrFallback(primary, fallback)
    if C_Texture.GetAtlasExists(primary) then
        return primary
    end

    return fallback
end

function TalkingHead:Initialize()
    if self.Initialized then return end
    hooksecurefunc(OutLoud.Database, "SetShowPortrait", function()
        if not OutLoud.Database:GetShowPortrait() then self:DiscardPreparedPortraits() end
    end)
    self.Initialized = true
end

local function ResetInterruptedPresentation(self)
    local main = self.Frame.MainFrame
    self.State, self.Transition = "Closed", nil
    main.TalkingHeadsInAnim:SetScript("OnFinished", nil)
    main.Close:SetScript("OnFinished", nil)
    self:StopAnimations()
    -- UIParent may be hidden while the child is still marked shown.
    if self.Frame:IsShown() then self.Frame:Hide() end
end

function TalkingHead:GetPresentation(showPortrait)
    local view = self.Presentations[showPortrait]
    if view then return view end

    local template = showPortrait and "OutLoudTalkingHeadTemplate" or "OutLoudTextOnlyTalkingHeadTemplate"
    local frame = CreateFrame("Frame", nil, UIParent, template)
    frame:Hide()
    frame:SetAlpha(1)
    frame:ClearAllPoints()
    local presentation = OutLoud.Client.TalkingHead
    frame:SetPoint(presentation.point, UIParent, presentation.point, 0, presentation.offsetY)
    frame:SetScale(presentation.scale)
    frame:SetFrameStrata(presentation.strata)
    frame:SetFrameLevel(1)

    local main = frame.MainFrame
    local textFrame = frame.TextFrame
    local viewport = textFrame.Scroll
    local contentInset = PARCHMENT_EDGE_INSET + TEXT_ONLY_CONTENT_PADDING
    local viewportInset = showPortrait and PORTRAIT_VIEWPORT_INSET or contentInset
    viewport:SetPoint("TOPLEFT", frame.NameFrame.Name, "BOTTOMLEFT", 0, -TEXT_TOP_OFFSET)
    viewport:SetPoint("BOTTOMRIGHT", textFrame, "BOTTOMRIGHT", -viewportInset, viewportInset)
    local dialogText = viewport.Content.Text
    viewport:SetClipsChildren(true)
    viewport:EnableMouseWheel(true)

    -- Methods supplied by Blizzard's native MinimalScrollBar template.
    ---@class OutLoudTalkingHeadScrollBar : EventFrame
    ---@field SetHideIfUnscrollable fun(self: OutLoudTalkingHeadScrollBar, hide: boolean)
    ---@field SetScrollPercentage fun(self: OutLoudTalkingHeadScrollBar, percentage: number, forceImmediate?: boolean)
    ---@field SetVisibleExtentPercentage fun(self: OutLoudTalkingHeadScrollBar, percentage: number)
    ---@field SetPanExtentPercentage fun(self: OutLoudTalkingHeadScrollBar, percentage: number)
    ---@field ScrollStepInDirection fun(self: OutLoudTalkingHeadScrollBar, direction: number)
    ---@field GetThumb fun(self: OutLoudTalkingHeadScrollBar): Button
    ---@field GetTrack fun(self: OutLoudTalkingHeadScrollBar): Frame
    ---@field UnregisterUpdate fun(self: OutLoudTalkingHeadScrollBar)
    ---@field Back Button
    ---@field Forward Button
    local scrollBar = CreateFrame("EventFrame", nil, textFrame, "MinimalScrollBar")
    ---@cast scrollBar OutLoudTalkingHeadScrollBar
    -- Center the Text Only scrollbar within the padding outside the viewport.
    local scrollBarOffset = showPortrait and 8 or (TEXT_ONLY_CONTENT_PADDING - MINIMAL_SCROLLBAR_WIDTH) / 2
    scrollBar:SetPoint("TOPLEFT", viewport, "TOPRIGHT", scrollBarOffset, -4)
    scrollBar:SetPoint("BOTTOMLEFT", viewport, "BOTTOMRIGHT", scrollBarOffset, showPortrait and 10 or 0)
    -- Use smaller arrow gaps for this short viewport, keeping the native artwork.
    scrollBar:GetTrack():SetPoint("TOP", scrollBar, "TOP", 0, -12)
    scrollBar:GetTrack():SetPoint("BOTTOM", scrollBar, "BOTTOM", 0, 12)
    -- Keep the native wheel step controller while hiding all its artwork.
    scrollBar:SetHideIfUnscrollable(false)
    scrollBar:Hide()
    local name = frame.NameFrame.Name
    if showPortrait then
        name:SetPoint("TOPLEFT", frame.PortraitFrame.Portrait, "TOPRIGHT", 2, -19)
        main.Overlay:SetFrameLevel(main.Model:GetFrameLevel() + 1)
    else
        name:SetPoint("TOPLEFT", frame.NameFrame, "TOPLEFT", contentInset, -29)
        name:SetPoint("RIGHT", frame.NameFrame, "RIGHT", -59, 0)
    end
    name:SetShadowColor(0, 0, 0, 0)
    dialogText:SetTextColor(0, 0, 0, 1)
    dialogText:SetShadowColor(0, 0, 0, 0)

    main.CloseButton:SetScript("OnClick", function()
        if self.View ~= view then
            frame:Hide()
            return
        end
        -- A stale window or interrupted exit cannot rely on Close.OnFinished.
        if self.State == "Closed" or self.State == "Closing" then
            ResetInterruptedPresentation(self)
        end
        OutLoud.Narration:Stop(nil, "Talking Head close")
    end)

    local spinner = CreateFrame("Frame", nil, frame, "LoadingSpinnerTemplate")
    spinner:Hide()
    spinner:SetSize(24, 24)
    spinner:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -14, 18)

    view = {
        Frame = frame,
        Background = frame.BackgroundFrame.TextBackground,
        NameText = name,
        DialogText = dialogText,
        TextViewport = viewport,
        TextContent = viewport.Content,
        TextScrollBar = scrollBar,
        Spinner = spinner,
        FadeInGroups = {
            main.TalkingHeadsInAnim, frame.NameFrame.Fadein, textFrame.Fadein, frame.BackgroundFrame.Fadein,
        },
        CloseGroups = {
            frame.NameFrame.Close, textFrame.Close, frame.BackgroundFrame.Close, main.Close,
        },
        Decorations = { main.Sheen, main.TextSheen },
        AnimatedRegions = { frame.BackgroundFrame.TextBackground, name, main.CloseButton },
    }
    dialogText:SetWordWrap(true)
    if showPortrait then
        local portraitFrame = frame.PortraitFrame
        view.FadeInGroups[#view.FadeInGroups + 1] = portraitFrame.Fadein
        table.insert(view.CloseGroups, #view.CloseGroups, portraitFrame.Close)
        for _, region in ipairs({ main.Model, main.Model.PortraitBg, portraitFrame.Portrait }) do
            view.AnimatedRegions[#view.AnimatedRegions + 1] = region
        end
        local overlay = main.Overlay
        for _, region in ipairs({ overlay.Glow_TopBar, overlay.Glow_LeftBar, overlay.Glow_RightBar }) do
            view.Decorations[#view.Decorations + 1] = region
        end
    end
    for _, region in ipairs(view.Decorations) do
        view.AnimatedRegions[#view.AnimatedRegions + 1] = region
    end
    view.AnimationGroups = {}
    for _, groups in ipairs({ view.FadeInGroups, view.CloseGroups }) do
        for _, group in ipairs(groups) do
            view.AnimationGroups[#view.AnimationGroups + 1] = group
        end
    end
    view.AnimationGroups[#view.AnimationGroups + 1] = textFrame.SentenceOut
    view.AnimationGroups[#view.AnimationGroups + 1] = textFrame.SentenceIn

    viewport:SetScript("OnSizeChanged", function()
        if self.View == view then self:UpdateTextLayout() end
    end)
    viewport:SetScript("OnShow", function()
        if self.View == view then self:UpdateTextLayout() end
    end)
    viewport:SetScript("OnVerticalScroll", function(_, offset)
        if self.View == view and not self.SyncingScrollBar then
            self:SetTextScroll(offset)
        end
    end)
    viewport:SetScript("OnMouseWheel", function(_, delta)
        if self.View ~= view or (self.State ~= "Opening" and self.State ~= "Opened") then return end
        self:PauseAutoScroll()
        scrollBar:ScrollStepInDirection(-delta)
    end)
    scrollBar:RegisterCallback("OnScroll", function(_, percentage)
        -- Native SetScrollPercentage also emits OnScroll for programmatic updates.
        if self.View == view and not self.SyncingScrollBar
            and (self.State == "Opening" or self.State == "Opened") then
            self:PauseAutoScroll()
            self:SetTextScroll(percentage * (self.ScrollMax or 0))
        end
    end, self)
    scrollBar:GetThumb():HookScript("OnMouseDown", function(_, button)
        if self.View == view and button == "LeftButton" then
            self:PauseAutoScroll()
        end
    end)
    scrollBar:HookScript("OnHide", function()
        scrollBar:UnregisterUpdate()
    end)
    frame:HookScript("OnHide", function()
        if self.View ~= view then return end
        self:ParkPortrait()
        self:SetLoading(false)
        self:SetScrollInteractionEnabled(false)
        self:StopTextFlow(true)
        if self.State ~= "Closed" then
            ResetInterruptedPresentation(self)
            OutLoud.Narration:Stop(nil, "Talking Head hidden")
        end
    end)
    self.Presentations[showPortrait] = view
    return view
end

function TalkingHead:InitializePortraitSlots()
    if self.PortraitSlots then return end
    local container = self:GetPresentation(true).Frame.MainFrame.Model
    self.PortraitSlots = {}
    for index = 1, 2 do
        local model = CreateFrame("PlayerModel", nil, UIParent)
        model:SetAllPoints(container)
        model:SetAlpha(0)
        model:Show()
        self.PortraitSlots[index] = { model = model }
    end
end

local function ClearPortrait(self, slot)
    if self.LatestPortrait == slot.portrait then self.LatestPortrait = nil end
    slot.portrait = nil
    slot.model:ClearModel()
end

function TalkingHead:DiscardPreparedPortraits()
    if not self.PortraitSlots then return end
    for _, slot in ipairs(self.PortraitSlots) do
        if slot == self.ActivePortrait then
            -- Invalidate reuse now; keep the visible model until its exit finishes.
            slot.portrait = nil
        elseif slot.portrait then
            ClearPortrait(self, slot)
        end
    end
    self.LatestPortrait = nil
end

function TalkingHead:ReleasePortrait(portrait)
    if not portrait or portrait.dialogue or portrait.request then return end
    local slot = portrait.slot
    if slot ~= self.ActivePortrait and slot.portrait == portrait then ClearPortrait(self, slot) end
end

function TalkingHead:ReleaseDialoguePortrait(portrait)
    if not portrait then return end
    portrait.dialogue = nil
    self:ReleasePortrait(portrait)
end

function TalkingHead:GetSparePortraitSlot()
    local first, second = self.PortraitSlots[1], self.PortraitSlots[2]
    if first == self.ActivePortrait then return second end
    if second == self.ActivePortrait or not first.portrait then return first end
    if not second.portrait or first.portrait == self.LatestPortrait then return second end
    return first
end

function TalkingHead:PreparePortrait(unit)
    if not OutLoud.Database:GetShowPortrait() or not UnitExists(unit) then return end
    self:InitializePortraitSlots()
    local slot = self:GetSparePortraitSlot()
    ClearPortrait(self, slot)
    local portrait = {
        slot = slot, unit = unit, name = UnitName(unit) or "Unknown",
        faction = UnitFactionGroup(unit), dialogue = true,
    }
    slot.portrait = portrait
    self.LatestPortrait = portrait
    -- A shown, transparent model avoids binding under the hidden presentation.
    -- Ignore SetUnit's return value; it is not a readiness signal.
    local called, message = pcall(slot.model.SetUnit, slot.model, unit)
    if not called then
        ClearPortrait(self, slot)
        OutLoud:Debug("NPC portrait binding failed:", tostring(message))
        return
    end
    local ready, id = pcall(slot.model.GetModelFileID, slot.model)
    if ready and id and id ~= 0 then portrait.modelFileID = id end
    return portrait
end

function TalkingHead:ConfirmPortrait(portrait, speaker)
    if portrait.slot.portrait ~= portrait or portrait.name ~= speaker.name then return end
    local model = portrait.slot.model
    local ready, id = pcall(model.GetModelFileID, model)
    if not ready or not id or id == 0 or id ~= speaker.modelFileID then return end
    if portrait.modelFileID and portrait.modelFileID ~= id then return end
    portrait.modelFileID = id
    return portrait
end

function TalkingHead:GetDialoguePortrait(dialogue, unit, speaker)
    if not OutLoud.Database:GetShowPortrait() then return end
    local portrait = dialogue.portrait
    if not portrait or portrait.slot.portrait ~= portrait then
        -- A current dialogue can be read after portraits are turned back on.
        self:ReleaseDialoguePortrait(portrait)
        portrait = self:PreparePortrait(unit)
        dialogue.portrait = portrait
    end
    if portrait then return self:ConfirmPortrait(portrait, speaker) end
end

function TalkingHead:ParkPortrait()
    local slot = self.ActivePortrait
    if not slot then return end
    self.ActivePortrait = nil
    slot.model:SetAlpha(0)
    slot.model:SetParent(UIParent)
    if slot.portrait then
        self:ReleasePortrait(slot.portrait)
    else
        slot.model:ClearModel()
    end
end

function TalkingHead:ShowPortrait(speaker)
    local portrait = speaker.portrait
    local container = self.Frame.MainFrame.Model
    local slot
    if speaker.unit == "player" then
        self:InitializePortraitSlots()
        slot = self:GetSparePortraitSlot()
        ClearPortrait(self, slot)
    elseif portrait and portrait.slot.portrait == portrait and portrait.modelFileID
        and portrait.slot.model:GetModelFileID() == portrait.modelFileID then
        slot = portrait.slot
    end
    if not slot then
        container:Hide()
        return
    end
    self.ActivePortrait = slot
    container:Show()
    local model = slot.model
    model:SetParent(container)
    model:SetFrameLevel(container:GetFrameLevel())
    model:SetAlpha(1)
    if speaker.unit == "player" then model:SetUnit("player") end
    model:SetAnimation(0, 0)
    if model.SetPortraitZoom then model:SetPortraitZoom(1) end
end

function TalkingHead:SetScrollInteractionEnabled(enabled)
    self.View.TextViewport:EnableMouseWheel(enabled)
    local scrollBar = self.View.TextScrollBar
    scrollBar:EnableMouseWheel(enabled)
    scrollBar:GetTrack():EnableMouse(enabled)
    scrollBar:GetThumb():EnableMouse(enabled)
    scrollBar.Back:EnableMouse(enabled)
    scrollBar.Forward:EnableMouse(enabled)
    if not enabled then scrollBar:UnregisterUpdate() end
end

function TalkingHead:StopAnimations()
    for _, group in ipairs(self.View.AnimationGroups) do
        group:Stop()
    end
end

function TalkingHead:ResetAnimations()
    self:StopTextFlow(true)
    self:StopAnimations()
    self.Frame:SetAlpha(1)
    self.Frame.TextFrame:SetAlpha(0)
    self:SetScrollInteractionEnabled(false)
    for _, region in ipairs(self.View.AnimatedRegions) do
        region:SetAlpha(0.01)
    end
end

function TalkingHead:Show(speaker, text, onOpening)
    if self.State ~= "Closed" then return false, "talking-head-busy" end
    local showPortrait = OutLoud.Database:GetShowPortrait()
    local view = self:GetPresentation(showPortrait)
    if self.View ~= view then self.ScrollMax = 0 end
    self.View, self.Frame = view, view.Frame

    self:ResetAnimations()
    local transition = {}
    self.State, self.Transition = "Opening", transition
    self.Frame.MainFrame.TalkingHeadsInAnim:SetScript("OnFinished", function()
        if self.State ~= "Opening" or self.Transition ~= transition then return end
        self.State = "Opened"
        self.Frame.MainFrame.TalkingHeadsInAnim:SetScript("OnFinished", nil)
        local progress = self.OpeningProgress
        self.OpeningProgress = nil
        if progress then self:OnTextProgress(progress.text, progress.chunk) end
    end)

    local faction = speaker.faction

    local textureKit
    if faction == "Horde" then
        textureKit = "TalkingHeads-Horde"
    elseif faction == "Alliance" then
        textureKit = "TalkingHeads-Alliance"
    else
        textureKit = "TalkingHeads-Neutral"
    end

    view.Background:SetAtlas(
        AtlasOrFallback(textureKit .. "-TextBackground", "TalkingHeads-TextBackground"), true
    )
    if showPortrait then
        self.Frame.MainFrame.Model.PortraitBg:SetAtlas(
            AtlasOrFallback(textureKit .. "-PortraitBg", "TalkingHeads-PortraitBg"), true
        )
        self.Frame.PortraitFrame.Portrait:SetAtlas(
            AtlasOrFallback(textureKit .. "-PortraitFrame", "TalkingHeads-Alliance-PortraitFrame"), true
        )
    end

    view.NameText:SetText(speaker.name)
    self:PrepareText(text)

    if faction == "Alliance" then
        view.NameText:SetTextColor(0.02, 0.17, 0.33, 1)
    elseif faction == "Horde" then
        view.NameText:SetTextColor(0.28, 0.02, 0.02, 1)
    else
        view.NameText:SetTextColor(0.33, 0.16, 0.02, 1)
    end

    self.Frame:Show()
    if self.State ~= "Opening" or self.Transition ~= transition then return true end
    if showPortrait then
        local portraitOK, portraitError = pcall(self.ShowPortrait, self, speaker)
        if not portraitOK then
            self:ParkPortrait()
            self.Frame.MainFrame.Model:Hide()
            OutLoud:Debug("Talking Head portrait unavailable:", tostring(portraitError))
        end
    end
    self:SetLoading(true)
    self:SetScrollInteractionEnabled(true)
    for _, group in ipairs(self.View.FadeInGroups) do
        group:Play()
    end
    if self.State == "Opening" and self.Transition == transition and onOpening then
        onOpening(transition)
    end
    return true
end

function TalkingHead:PrepareText(text)
    self.DisplayChunk = 1
    self:SetDisplayedText(OutLoud.TTS:BuildSpeechChunks(text or "")[1] or "")
end

function TalkingHead:StopTextFlow(resetScroll)
    self:StopAutoScroll()
    self.PlaybackActive = false
    self.View.TextScrollBar:UnregisterUpdate()
    self.PendingSentence, self.OpeningProgress, self.SentenceTransition = nil, nil, nil
    self.Frame.TextFrame.SentenceOut:SetScript("OnFinished", nil)
    self.Frame.TextFrame.SentenceOut:Stop()
    self.Frame.TextFrame.SentenceIn:Stop()
    if resetScroll then
        self.ManualScrollPaused = false
        self:SetTextScroll(0)
    end
end

function TalkingHead:SetTextScroll(position)
    local range = self.ScrollMax or 0
    local clamped = math.max(0, math.min(range, position))
    self.ScrollPosition = clamped
    self.SyncingScrollBar = true
    self.View.TextViewport:SetVerticalScroll(clamped)
    self.View.TextScrollBar:SetScrollPercentage(
        range > 0 and clamped / range or 0, ScrollBoxConstants.NoScrollInterpolation
    )
    self.SyncingScrollBar = false
end

function TalkingHead:UpdateTextLayout()
    local width = self.View.TextViewport:GetWidth()
    local height = self.View.TextViewport:GetHeight()
    if width <= 0 or height <= 0 then return end
    self.View.DialogText:SetWidth(width)
    self.View.DialogText:SetHeight(0)
    local textHeight = self.View.DialogText:GetStringHeight()
    self.View.DialogText:SetHeight(textHeight)
    self.View.TextContent:SetSize(width, math.max(height, textHeight))
    self.View.TextViewport:UpdateScrollChildRect()
    self.ScrollMax = math.max(0, textHeight - height)
    self.SyncingScrollBar = true
    self.View.TextScrollBar:SetVisibleExtentPercentage(height / math.max(height, textHeight))
    self.View.TextScrollBar:SetPanExtentPercentage(
        self.ScrollMax > 0 and math.min(1, MANUAL_SCROLL_STEP / self.ScrollMax) or 0
    )
    self.SyncingScrollBar = false
    self:SetTextScroll(self.ScrollPosition or self.View.TextViewport:GetVerticalScroll())
    if self.ScrollPosition >= self.ScrollMax then
        self:StopAutoScroll()
    elseif not self.AutoScrolling and not self.AutoScrollDelayTimer then
        -- Layout updates must not restart an active page or its pending pause.
        self:StartAutoScroll()
    end
end

function TalkingHead:SetDisplayedText(text)
    self:StopAutoScroll()
    self.View.TextScrollBar:UnregisterUpdate()
    self.PlaybackActive = false
    self.ManualScrollPaused = false
    self.View.DialogText:SetText(text)
    self:UpdateTextLayout()
    self:SetTextScroll(0)
end

function TalkingHead:CancelAutoScrollDelay()
    local timer = self.AutoScrollDelayTimer
    self.AutoScrollDelayTimer = nil
    if timer then
        timer:Cancel()
    end
end

function TalkingHead:StopAutoScroll()
    self:CancelAutoScrollDelay()
    if self.View.TextViewport then
        self.View.TextViewport:SetScript("OnUpdate", nil)
    end
    self.AutoScrolling = false
end

function TalkingHead:PauseAutoScroll()
    self.ManualScrollPaused = true
    if self.PendingSentence then
        self.PendingSentence.manualScrollPaused = true
    end
    self:StopAutoScroll()
end

function TalkingHead:StartAutoScroll(delay)
    self:StopAutoScroll()
    local viewport = self.View.TextViewport
    local start = self.ScrollPosition or viewport:GetVerticalScroll()
    if not CanAutoScroll(self)
        or start >= (self.ScrollMax or 0) or viewport:GetHeight() <= 0 then
        return
    end

    local delayTimer
    delayTimer = C_Timer.NewTimer(delay or INITIAL_SCROLL_DELAY, function()
        -- A cancelled/replaced delay must never resume a newer display.
        if self.AutoScrollDelayTimer ~= delayTimer then return end
        self.AutoScrollDelayTimer = nil
        local position = self.ScrollPosition or viewport:GetVerticalScroll()
        if not CanAutoScroll(self)
            or position >= (self.ScrollMax or 0) then
            return
        end

        local pageDistance = viewport:GetHeight() * SCROLL_PAGE_FACTOR
        local target = math.min(position + pageDistance, self.ScrollMax or 0)
        if target <= position then return end

        self.AutoScrolling = true
        viewport:SetScript("OnUpdate", function(_, elapsed)
            if not self.AutoScrolling then return end
            if not CanAutoScroll(self) then
                self:StopAutoScroll()
                return
            end

            local maximum = self.ScrollMax or 0
            local pageTarget = math.min(target, maximum)
            local nextPosition = (self.ScrollPosition or 0) + SCROLL_SPEED * elapsed
            if nextPosition >= pageTarget then
                self:SetTextScroll(pageTarget)
                self:StopAutoScroll()
                if self.ScrollPosition < maximum then
                    self:StartAutoScroll(SCROLL_PAUSE)
                end
                return
            end
            self:SetTextScroll(nextPosition)
        end)
    end)
    self.AutoScrollDelayTimer = delayTimer
end

function TalkingHead:OnTextProgress(text, chunk)
    if self.State == "Opening" then
        -- Preserve the entrance fades while speech/bookmarks can already progress.
        self.OpeningProgress = { text = text, chunk = chunk }
        return
    end
    if not self.Frame or not self.Frame:IsShown() or self.State ~= "Opened" then return end
    if chunk < self.DisplayChunk then return end
    if chunk > self.DisplayChunk then
        self.DisplayChunk = chunk
        self.PendingSentence = { text = text }
        self:StopAutoScroll()
        self.View.TextScrollBar:UnregisterUpdate()
        self.PlaybackActive = false
        self.ManualScrollPaused = false
        local textFrame = self.Frame.TextFrame
        if not textFrame.SentenceOut:IsPlaying() then
            local alpha = textFrame:GetAlpha()
            textFrame.Fadein:Stop()
            textFrame.SentenceIn:Stop()
            textFrame:SetAlpha(alpha)
            textFrame.SentenceOut.Alpha:SetFromAlpha(alpha)
            local transition, sentenceTransition = self.Transition, {}
            self.SentenceTransition = sentenceTransition
            textFrame.SentenceOut:SetScript("OnFinished", function()
                if self.State ~= "Opened" or self.Transition ~= transition
                    or self.SentenceTransition ~= sentenceTransition then return end
                self.SentenceTransition = nil
                textFrame.SentenceOut:SetScript("OnFinished", nil)
                local pending = self.PendingSentence
                if not pending then return end
                self.PendingSentence = nil
                self:SetDisplayedText(pending.text)
                self.ManualScrollPaused = pending.manualScrollPaused
                self.PlaybackActive = true
                textFrame:SetAlpha(0)
                textFrame.SentenceIn:Play()
                self:StartAutoScroll()
            end)
            textFrame.SentenceOut:Play()
        end
    elseif not self.PendingSentence and not self.PlaybackActive then
        -- Narration forwards this only for a current owned playback bookmark.
        self.PlaybackActive = true
        self:StartAutoScroll()
    end
end

function TalkingHead:FinishTextPlayback(reason)
    if self.ActivePortrait then self.ActivePortrait.model:SetAnimation(0, 0) end
    if reason == "finished" and self.State == "Opened" then
        if self.PendingSentence then
            self:SetDisplayedText(self.PendingSentence.text)
        end
        self:UpdateTextLayout()
    end
    local textFrame = self.Frame.TextFrame
    local alpha = textFrame:GetAlpha()
    self:StopTextFlow(reason ~= "finished")
    textFrame:SetAlpha(alpha)
end

function TalkingHead:SetLoading(isLoading)
    self.IsLoading = not not isLoading
    if self.IsLoading then
        self.View.Spinner:Show()
    else
        self.View.Spinner:Hide()
    end
end

function TalkingHead:Hide(reason, diagnosticTrigger)
    if self.State == "Closed" or self.State == "Closing" then return end
    local transition = {}
    self.State, self.Transition = "Closing", transition
    self:SetLoading(false)
    self:SetScrollInteractionEnabled(false)
    self.Frame.MainFrame.TalkingHeadsInAnim:SetScript("OnFinished", nil)
    -- Invalidate opening first; native STOP may synchronously emit playback events.
    OutLoud.Narration:OnClosing(reason, diagnosticTrigger)
    if self.State ~= "Closing" or self.Transition ~= transition then return end
    if self.ActivePortrait then self.ActivePortrait.model:SetAnimation(0, 0) end
    local textFrame = self.Frame.TextFrame
    local alpha = textFrame:GetAlpha()
    self:StopTextFlow(reason ~= "finished")
    -- Native Stop resets Scale/Translation effects before the exit.
    self:StopAnimations()
    textFrame:SetAlpha(alpha)
    textFrame.Close.Alpha:SetFromAlpha(alpha)
    for _, region in ipairs(self.View.Decorations) do
        region:SetAlpha(0)
    end
    self.Frame.MainFrame.Close:SetScript("OnFinished", function()
        if self.State ~= "Closing" or self.Transition ~= transition then return end
        self.State, self.Transition = "Closed", nil
        self.Frame.MainFrame.Close:SetScript("OnFinished", nil)
        self:ParkPortrait()
        self.Frame:Hide()
        OutLoud.Narration:OnClosed()
    end)
    for _, group in ipairs(self.View.CloseGroups) do
        group:Play()
    end
end
