local AddonName, OutLoud = ...

local SettingsPage = {}
OutLoud.UI.SettingsPage = SettingsPage

local AUTO_NARRATION_DESCRIPTION = "Automatically starts narration for the selected sources when their text is ready. Quest includes details, progress and reward pages. Gossip text changes start a new reading; readable items continue page by page. Quest Log narration remains manual."
local AUTO_DELAY_DESCRIPTION = "Waits before automatically starting quest, gossip or readable-item narration, allowing existing dialogue to finish first. This delay does not affect manual narration or continuation between item pages."

local VOICES_LAYOUT = {
    -- Align family labels with the radio descriptions and narrator controls.
    leftPadding = 31,
    rightPadding = 0,

    raceWidth = 120,

    voiceControlWidth = 250,
    columnGap = 10,
}

function SettingsPage:Initialize()
    if self.Initialized then
        return
    end

    local panel = CreateFrame("Frame")
    local category = Settings.RegisterCanvasLayoutCategory(panel, "Out Loud")
    Settings.RegisterAddOnCategory(category)

    self.Panel = panel
    self.Category = category

    self:CreateScrollContainer()
    self:CreateHeader()

    self:CreateVoiceAssignmentSection()
    local voicesAnchor = self:CreateVoicesSection()
    self:CreateReadingSection(voicesAnchor)
    self:RefreshVoiceAssignment()
    self:UpdateScrollLayout()

    self.Initialized = true
end

function SettingsPage:CreateScrollContainer()
    local scroll = CreateFrame("ScrollFrame", nil, self.Panel)
    scroll:SetPoint("TOPLEFT", self.Panel, "TOPLEFT", 0, 0)
    -- Reserve room for the template's scrollbar outside the clipped viewport.
    scroll:SetPoint("BOTTOMRIGHT", self.Panel, "BOTTOMRIGHT", -32, 14)
    scroll:EnableMouseWheel(true)

    -- The Core API annotations omit the scrollbar methods supplied by this template.
    ---@class OutLoudSettingsScrollBar : EventFrame
    ---@field SetHideIfUnscrollable fun(self: OutLoudSettingsScrollBar, hide: boolean)
    ---@field SetScrollPercentage fun(self: OutLoudSettingsScrollBar, percentage: number, forceImmediate?: boolean)
    ---@field SetVisibleExtentPercentage fun(self: OutLoudSettingsScrollBar, percentage: number)
    ---@field SetPanExtentPercentage fun(self: OutLoudSettingsScrollBar, percentage: number)
    ---@field ScrollStepInDirection fun(self: OutLoudSettingsScrollBar, direction: number)
    local scrollBar = CreateFrame("EventFrame", nil, self.Panel, "MinimalScrollBar")
    ---@cast scrollBar OutLoudSettingsScrollBar
    scrollBar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 8, 0)
    scrollBar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 8, 0)
    scrollBar:SetHideIfUnscrollable(true)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    content:SetPoint("TOPLEFT")
    scroll:SetScrollChild(content)

    self.ScrollFrame = scroll
    self.ScrollBar = scrollBar
    self.Content = content

    -- SetScrollPercentage emits OnScroll even when its value has not changed.
    local syncingScrollBar = false
    scroll:SetScript("OnVerticalScroll", function(_, offset)
        if syncingScrollBar then
            return
        end

        local range = math.max(0, scroll:GetVerticalScrollRange())
        local percentage = range > 0 and offset / range or 0
        syncingScrollBar = true
        scrollBar:SetScrollPercentage(percentage, ScrollBoxConstants.NoScrollInterpolation)
        syncingScrollBar = false
    end)
    scrollBar:RegisterCallback("OnScroll", function(_, percentage)
        if not syncingScrollBar then
            self:SetScrollPosition(percentage * math.max(0, scroll:GetVerticalScrollRange()))
        end
    end, scroll)

    scroll:SetScript("OnMouseWheel", function(_, delta)
        scrollBar:ScrollStepInDirection(-delta)
    end)
    scroll:SetScript("OnSizeChanged", function()
        self:UpdateScrollLayout()
    end)
    scroll:SetScript("OnShow", function()
        OutLoud.VoiceSelection:RefreshVoices()
        self:UpdateScrollLayout()
    end)
end

function SettingsPage:SetScrollPosition(position)
    local scroll = self.ScrollFrame
    local range = math.max(0, scroll:GetVerticalScrollRange())
    scroll:SetVerticalScroll(math.max(0, math.min(range, position)))
end

function SettingsPage:UpdateScrollLayout()
    local scroll, content = self.ScrollFrame, self.Content
    content:SetWidth(math.max(1, scroll:GetWidth()))

    if not self.AutoNarrateDescription then
        return
    end

    self:UpdateVoiceWidths(content:GetWidth())
    -- Keep the existing description width unless the viewport requires wrapping.
    local descriptionWidth = math.max(1, math.min(620, content:GetWidth() - 45))
    for _, description in ipairs({
        self.SingleVoiceDescription, self.RaceGenderDescription, self.NarratorVoiceDescription,
    }) do
        description:SetWidth(descriptionWidth)
    end
    if self.AutoNarrateDescription then
        self.AutoNarrateDescription:SetWidth(descriptionWidth)
    end
    if self.AutoNarrationDelayDescription then
        self.AutoNarrationDelayDescription:SetWidth(descriptionWidth)
    end
    if self.AutoCloseDescription then
        self.AutoCloseDescription:SetWidth(descriptionWidth)
    end
    if self.SpeechRateDescription then
        self.SpeechRateDescription:SetWidth(descriptionWidth)
    end
    if self.TTSSeparatorSoundDescription then
        self.TTSSeparatorSoundDescription:SetWidth(descriptionWidth)
    end
    if self.TTSVolumeDescription then
        self.TTSVolumeDescription:SetWidth(descriptionWidth)
    end
    if self.ShowPortraitDescription then
        self.ShowPortraitDescription:SetWidth(descriptionWidth)
    end
    if self.SpeechFilterDescription then
        self.SpeechFilterDescription:SetWidth(descriptionWidth)
        self.FilteredWordsField:SetWidth(descriptionWidth)
        self.EllipsisDescription:SetWidth(descriptionWidth)
    end

    local lastDescription = self.ShowPortraitDescription or self.TTSVolumeDescription or self.TTSSeparatorSoundDescription
        or self.SpeechRateDescription or self.AutoNarrationDelayDescription or self.AutoNarrateDescription
    local lastControl = self.EllipsisDescription or lastDescription
    local top, bottom = content:GetTop(), lastControl:GetBottom()
    if top and bottom then
        content:SetHeight(math.max(1, top - bottom + 24))
    end

    local position = scroll:GetVerticalScroll()
    scroll:UpdateScrollChildRect()
    local range = math.max(0, scroll:GetVerticalScrollRange())
    local visiblePercentage = 1
    if content:GetHeight() > 0 then
        visiblePercentage = math.max(0, math.min(1, scroll:GetHeight() / content:GetHeight()))
    end
    self.ScrollBar:SetVisibleExtentPercentage(visiblePercentage)
    self.ScrollBar:SetPanExtentPercentage(range > 0 and math.min(1, 36 / range) or 0)
    self:SetScrollPosition(position)
    local percentage = range > 0 and scroll:GetVerticalScroll() / range or 0
    self.ScrollBar:SetScrollPercentage(percentage, ScrollBoxConstants.NoScrollInterpolation)
end

function SettingsPage:UpdateVoiceWidths(contentWidth)
    self.VoicesColumns:SetWidth(math.max(1, contentWidth - 14))
    -- Preserve the 250-pixel controls unless the scrollbar gutter makes them crowd.
    local available = contentWidth - 14 - VOICES_LAYOUT.leftPadding
        - VOICES_LAYOUT.raceWidth - VOICES_LAYOUT.rightPadding
        - 2 * VOICES_LAYOUT.columnGap
    local width = math.max(100, math.min(VOICES_LAYOUT.voiceControlWidth, available / 2))

    for _, row in ipairs(self.VoiceRows) do
        for _, combo in ipairs({ row.MaleComboBox, row.FemaleComboBox }) do
            combo.Frame:SetWidth(width)
            combo.Dropdown:SetWidth(width - 80)
        end
    end

    local femaleCenter = VOICES_LAYOUT.rightPadding + width / 2
    local maleCenter = femaleCenter + width + VOICES_LAYOUT.columnGap
    self.VoicesMaleLabel:SetPoint("CENTER", self.VoicesColumns, "RIGHT", -maleCenter, 0)
    self.VoicesFemaleLabel:SetPoint("CENTER", self.VoicesColumns, "RIGHT", -femaleCenter, 0)
end

function SettingsPage:CreateHeader()
    local title = self.Content:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
    title:SetPoint("TOPLEFT", 7, -22)
    title:SetText(AddonName)

    local divider = self.Content:CreateTexture(nil, "ARTWORK")
    divider:SetPoint("TOPLEFT", 7, -50)
    divider:SetAtlas("Options_HorizontalDivider", true)
end

function SettingsPage:CreateVoiceAssignmentSection()
    local header = CreateFrame("Frame", nil, self.Content, "SettingsListSectionHeaderTemplate")
    header:SetPoint("TOPLEFT", 7, -70)
    header:SetPoint("TOPRIGHT", -7, -70)
    header.Title:SetText("Voices")
    self.VoiceAssignmentHeader = header

    local modes = OutLoud.VoiceSelection.AssignmentModes
    local previous = header
    for _, option in ipairs({
        { mode = modes.SINGLE, label = "Single Voice", key = "SingleVoice",
            description = "Use one voice for all narration or choose male and female voices independent of race." },
        { mode = modes.RACE_GENDER, label = "Multiple Voices", key = "RaceGender",
            description = "Assign different voices based on the speaker's family and gender." },
    }) do
        local mode = option.mode
        local button = CreateFrame("CheckButton", nil, self.Content, "UIRadioButtonTemplate")
        button:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", previous == header and 10 or -21, -16)
        button.text:SetFontObject(GameFontNormal)
        button.text:SetText(option.label)
        button:SetScript("OnClick", function()
            OutLoud.Database:SetVoiceMode(mode)
            self:RefreshVoiceAssignment()
        end)

        local description = self.Content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        description:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 21, -5)
        description:SetWidth(620)
        description:SetJustifyH("LEFT")
        description:SetJustifyV("TOP")
        description:SetWordWrap(true)
        description:SetText(option.description)
        self[option.key .. "Button"] = button
        self[option.key .. "Description"] = description
        previous = description
    end

    local assignmentLabel = self.Content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    assignmentLabel:SetPoint("TOPLEFT", self.SingleVoiceDescription, "BOTTOMLEFT", 0, -18)
    assignmentLabel:SetText("Voice Assignment")
    self.NarratorAssignmentLabel = assignmentLabel

    local assignments = OutLoud.Database.SingleVoiceAssignments
    local previousAssignment = assignmentLabel
    for _, option in ipairs({
        { assignment = assignments.ALL, label = "All Characters", key = "AllCharacters" },
        { assignment = assignments.CHARACTER, label = "Per Character", key = "PerCharacter" },
    }) do
        local assignment = option.assignment
        local button = CreateFrame("CheckButton", nil, self.Content, "UIRadioButtonTemplate")
        if previousAssignment == assignmentLabel then
            button:SetPoint("TOPLEFT", assignmentLabel, "BOTTOMLEFT", 0, -8)
        else
            button:SetPoint("LEFT", previousAssignment, "RIGHT", 145, 0)
        end
        button.text:SetFontObject(GameFontNormal)
        button.text:SetText(option.label)
        button:SetScript("OnClick", function()
            if not OutLoud.VoiceSelection:IsSingleVoiceMode() then return end
            OutLoud.Database:SetSingleVoiceAssignment(assignment)
            self:RefreshVoiceAssignment()
        end)
        self[option.key .. "Button"] = button
        previousAssignment = button
    end

    self.NarratorVoiceLabel = self.Content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    self.NarratorVoiceLabel:SetPoint("TOPLEFT", self.AllCharactersButton, "BOTTOMLEFT", 0, -18)
    self.NarratorVoiceLabel:SetText("Narrator Voice")
    self.NarratorModes = {}
    for _, option in ipairs({
        { label = "One Voice", byGender = false },
        { label = "Male & Female", byGender = true },
    }) do
        local byGender = option.byGender
        local button = CreateFrame("CheckButton", nil, self.Content, "UIRadioButtonTemplate")
        button:SetPoint("TOPLEFT", self.NarratorVoiceLabel, "BOTTOMLEFT", byGender and 165 or 0, -8)
        button.text:SetText(option.label)
        button:SetScript("OnClick", function()
            if not OutLoud.VoiceSelection:IsSingleVoiceMode() then return end
            OutLoud.Database:SetNarratorByGender(byGender)
            self:RefreshVoiceAssignment()
            self:UpdateScrollLayout()
        end)
        self.NarratorModes[byGender] = button
    end

    self.NarratorRows = {}
    local anchor = self.NarratorModes[false]
    local genders = OutLoud.VoiceSelection.Genders
    for _, option in ipairs({
        { label = "Shared Narrator" },
        { label = "Male Narrator", sex = genders.MALE },
        { label = "Female Narrator", sex = genders.FEMALE },
    }) do
        local sex = option.sex
        local label = self.Content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        label:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -18)
        label:SetText(option.label)
        local combo = OutLoud.Classes.ComboBox:New(self.Content, VOICES_LAYOUT.voiceControlWidth)
        combo.Frame:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -8)
        combo:Setup(self:GetVoiceOptions(), function()
            return OutLoud.Database:GetSingleVoice(sex)
        end, function(voiceID)
            OutLoud.Database:SetSingleVoice(voiceID, sex)
            self:RefreshVoiceAssignment()
        end)

        local reset = CreateFrame("Button", nil, self.Content, "UIPanelButtonTemplate")
        reset:SetSize(120, 22)
        reset:SetPoint("LEFT", combo.Frame, "RIGHT", 12, 0)
        reset:SetText("Reset to Global")
        reset:SetScript("OnClick", function()
            if not OutLoud.VoiceSelection:IsSingleVoiceMode()
                or OutLoud.Database:GetSingleVoiceAssignment() ~= assignments.CHARACTER then return end
            OutLoud.Database:ResetCharacterSingleVoice(sex)
            self:RefreshVoiceAssignment()
        end)
        table.insert(self.NarratorRows, { sex = sex, label = label, combo = combo, reset = reset })
        if sex then anchor = combo.Frame end
    end

    local description = self.Content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    description:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -8)
    description:SetWidth(620)
    description:SetJustifyH("LEFT")
    description:SetJustifyV("TOP")
    description:SetWordWrap(true)
    description:SetText("Male & Female uses the NPC's gender for quest dialogue and gossip. If it is unknown, or when reading the Quest Log or an item, it uses your character's gender. Reset to Global restores one voice for this character.")
    self.NarratorVoiceDescription = description

    self.RaceGenderButton:ClearAllPoints()
    self.RaceGenderButton:SetPoint("TOPLEFT", description, "BOTTOMLEFT", -21, -24)
end

function SettingsPage:RefreshVoiceAssignment()
    if not self.NarratorRows then return end
    local single = OutLoud.VoiceSelection:IsSingleVoiceMode()
    self.SingleVoiceButton:SetChecked(single)
    self.RaceGenderButton:SetChecked(not single)
    local character = OutLoud.Database:GetSingleVoiceAssignment()
        == OutLoud.Database.SingleVoiceAssignments.CHARACTER
    self.AllCharactersButton:SetChecked(not character)
    self.PerCharacterButton:SetChecked(character)
    for _, button in ipairs({ self.AllCharactersButton, self.PerCharacterButton }) do
        button:SetEnabled(single)
        button.text:SetFontObject(single and GameFontNormal or GameFontDisable)
    end
    self.NarratorAssignmentLabel:SetFontObject(single and GameFontNormal or GameFontDisable)
    self.NarratorVoiceLabel:SetFontObject(single and GameFontNormal or GameFontDisable)
    local byGender = OutLoud.Database:GetNarratorByGender()
    for mode, button in pairs(self.NarratorModes) do
        button:SetChecked(mode == byGender)
        button:SetEnabled(single)
        button.text:SetFontObject(single and GameFontNormal or GameFontDisable)
    end
    local lastVoice
    for _, row in ipairs(self.NarratorRows) do
        local visible = (row.sex ~= nil) == byGender
        row.label:SetShown(visible)
        row.combo.Frame:SetShown(visible)
        row.reset:SetShown(visible)
        if visible then lastVoice = row.combo.Frame end
        row.reset:SetEnabled(visible and single and character and OutLoud.Database:HasCharacterSingleVoice(row.sex))
        row.combo:SetEnabled(visible and single)
        row.combo:Refresh()
        row.label:SetFontObject(single and GameFontNormal or GameFontDisable)
    end
    self.NarratorVoiceDescription:ClearAllPoints()
    self.NarratorVoiceDescription:SetPoint("TOPLEFT", lastVoice, "BOTTOMLEFT", 0, -8)
    self.NarratorVoiceDescription:SetFontObject(single and GameFontHighlightSmall or GameFontDisableSmall)
    for _, row in ipairs(self.VoiceRows or {}) do
        row:SetEnabled(not single)
        row.MaleComboBox:Refresh()
        row.FemaleComboBox:Refresh()
    end
    if self.VoicesMaleLabel then
        self.VoicesFamilyLabel:SetFontObject(single and GameFontDisable or GameFontNormal)
        self.VoicesMaleLabel:SetFontObject(single and GameFontDisable or GameFontNormal)
        self.VoicesFemaleLabel:SetFontObject(single and GameFontDisable or GameFontNormal)
    end
end

function SettingsPage:CreateVoicesSection()
    local columns = CreateFrame("Frame", nil, self.Content)
    columns:SetPoint("TOPLEFT", self.RaceGenderDescription, "BOTTOMLEFT", -VOICES_LAYOUT.leftPadding, -18)
    columns:SetWidth(math.max(1, self.Content:GetWidth() - 14))
    columns:SetHeight(32)

    local raceLabel = columns:CreateFontString(
        nil,
        "ARTWORK",
        "GameFontNormal"
    )

    raceLabel:SetPoint(
        "LEFT",
        columns,
        "LEFT",
        VOICES_LAYOUT.leftPadding,
        0
    )

    raceLabel:SetWidth(VOICES_LAYOUT.raceWidth)
    raceLabel:SetJustifyH("LEFT")
    raceLabel:SetText("Family")

    local femaleCenter = VOICES_LAYOUT.rightPadding
        + (VOICES_LAYOUT.voiceControlWidth / 2)

    local maleCenter = VOICES_LAYOUT.rightPadding
        + VOICES_LAYOUT.voiceControlWidth
        + VOICES_LAYOUT.columnGap
        + (VOICES_LAYOUT.voiceControlWidth / 2)

    local maleLabel = columns:CreateFontString(
        nil,
        "ARTWORK",
        "GameFontNormal"
    )

    maleLabel:SetPoint(
        "CENTER",
        columns,
        "RIGHT",
        -maleCenter,
        0
    )

    maleLabel:SetText("Male")

    local femaleLabel = columns:CreateFontString(
        nil,
        "ARTWORK",
        "GameFontNormal"
    )

    femaleLabel:SetPoint(
        "CENTER",
        columns,
        "RIGHT",
        -femaleCenter,
        0
    )

    femaleLabel:SetText("Female")

    self.VoicesFamilyLabel = raceLabel
    self.VoicesColumns = columns
    self.VoicesMaleLabel = maleLabel
    self.VoicesFemaleLabel = femaleLabel

    return self:CreateVoiceRows(columns)
end

function SettingsPage:GetVoiceOptions()
    if self.VoiceOptions then
        return self.VoiceOptions
    end

    return self:RefreshVoiceOptions()
end

function SettingsPage:RefreshVoiceOptions()
    -- Existing dropdown callbacks share this table; refresh it in place.
    local options = self.VoiceOptions or {}
    for index = #options, 1, -1 do options[index] = nil end

    for _, voice in ipairs(OutLoud.TTS:GetVoices()) do
        -- A duplicate name cannot be persisted safely across enumerations.
        if OutLoud.VoiceSelection:GetVoiceName(voice.voiceID) then
            table.insert(options, {
                label = voice.name,
                value = voice.voiceID,
            })
        end
    end

    table.sort(options, function(a, b)
        local aName, bName = a.label:lower(), b.label:lower()
        if aName == bName then
            return a.label < b.label
        end
        return aName < bName
    end)
    table.insert(options, 1, { label = "Not set", value = nil })

    self.VoiceOptions = options

    return options
end

function SettingsPage:CreateVoiceRows(anchor)
    local selection = OutLoud.VoiceSelection
    local families = selection:GetFamilies()
    local voiceOptions = self:GetVoiceOptions()

    for _, row in ipairs(self.VoiceRows or {}) do
        row.Frame:Hide()
        row.Frame:ClearAllPoints()
    end
    self.VoiceRows = {}

    local previousFrame

    for _, family in ipairs(families) do
        local currentFamily = family

        local row = OutLoud.Classes.VoiceRow:New(
            self.Content,
            VOICES_LAYOUT
        )

        if previousFrame then
            row.Frame:SetPoint(
                "TOPLEFT",
                previousFrame,
                "BOTTOMLEFT",
                0,
                -4
            )

            row.Frame:SetPoint(
                "TOPRIGHT",
                previousFrame,
                "BOTTOMRIGHT",
                0,
                -4
            )
        else
            row.Frame:SetPoint(
                "TOPLEFT",
                anchor,
                "BOTTOMLEFT",
                0,
                -4
            )

            row.Frame:SetPoint(
                "TOPRIGHT",
                anchor,
                "BOTTOMRIGHT",
                0,
                -4
            )
        end

        row:Setup(
            selection:GetFamilyName(currentFamily),
            voiceOptions,

            function()
                return OutLoud.Database:GetVoice(
                    currentFamily,
                    selection.Genders.MALE
                )
            end,

            function(voiceID)
                OutLoud.Database:SetVoice(
                    currentFamily,
                    selection.Genders.MALE,
                    voiceID
                )
            end,

            function()
                return OutLoud.Database:GetVoice(
                    currentFamily,
                    selection.Genders.FEMALE
                )
            end,

            function(voiceID)
                OutLoud.Database:SetVoice(
                    currentFamily,
                    selection.Genders.FEMALE,
                    voiceID
                )
            end
        )

        table.insert(self.VoiceRows, row)
        previousFrame = row.Frame
    end

    local lastFrame = previousFrame or anchor
    self:RefreshVoiceAssignment()
    if self.ReadingHeader then
        self:AnchorReadingSection(lastFrame)
        self:UpdateScrollLayout()
    end

    return lastFrame
end

function SettingsPage:AnchorReadingSection(anchor)
    local header = self.ReadingHeader
    header:ClearAllPoints()
    header:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -24)
    header:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -24)
end

function SettingsPage:RefreshAutoNarrationDelay()
    local control = self.AutoNarrationDelaySlider
    if not control then return end
    local enabled = OutLoud.Database:HasAutoPlay()
    self.SyncingAutoNarrationDelay = true
    control:SetValue(OutLoud.Database:GetAutoNarrationDelay())
    self.SyncingAutoNarrationDelay = false
    control:SetEnabled(enabled)
    self.AutoNarrationDelayLabel:SetFontObject(enabled and GameFontNormal or GameFontDisable)
    self.AutoNarrationDelayDescription:SetFontObject(enabled and GameFontHighlightSmall or GameFontDisableSmall)
end

function SettingsPage:RefreshSpeechRate()
    local control = self.SpeechRateSlider
    if not control then return end
    self.SyncingSpeechRate = true
    control:SetValue(OutLoud.Database:GetSpeechRate())
    self.SyncingSpeechRate = false
    control:SetEnabled(true)
end

function SettingsPage:CreateSpeechRateControl(anchor)
    local label = self.Content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", -21, -18)
    label:SetText("Speech Rate")

    local control = CreateFrame("Frame", nil, self.Content, "MinimalSliderWithSteppersTemplate")
    ---@cast control OutLoudSettingsDelaySlider
    control:SetWidth(250)
    control:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -8)
    local range = OutLoud.Database.SpeechRate
    control:Init(OutLoud.Database:GetSpeechRate(), range.MIN, range.MAX,
        (range.MAX - range.MIN) / range.STEP, {
            [control.Label.Right] = function(value)
                return string.format(value > 0 and "+%d" or "%d", value)
            end,
            [control.Label.Min] = function() return "-10 (Slower)" end,
            [control.Label.Max] = function() return "+10 (Faster)" end,
        })
    control:RegisterCallback(control.Event.OnValueChanged, function(_, value)
        if not self.SyncingSpeechRate then
            OutLoud.Database:SetSpeechRate(value)
            self:RefreshSpeechRate()
        end
    end, self)
    control:HookScript("OnShow", function() self:RefreshSpeechRate() end)

    local reset = CreateFrame("Button", nil, self.Content, "UIPanelButtonTemplate")
    reset:SetSize(100, 22)
    reset:SetPoint("LEFT", control, "RIGHT", 72, 0)
    reset:SetText("Reset to 0")
    reset:SetScript("OnClick", function()
        OutLoud.Database:SetSpeechRate(range.DEFAULT)
        self:RefreshSpeechRate()
    end)

    local description = self.Content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    description:SetPoint("TOPLEFT", control, "BOTTOMLEFT", 21, -18)
    description:SetWidth(620)
    description:SetJustifyH("LEFT")
    description:SetJustifyV("TOP")
    description:SetWordWrap(true)
    description:SetText("Adjusts the speed of spoken narration. Zero is the normal speech rate.")
    self.SpeechRateSlider = control
    self.SpeechRateLabel = label
    self.SpeechRateResetButton = reset
    self.SpeechRateDescription = description
    self:RefreshSpeechRate()
end

-- Native checkbox used by the shared modern Settings page.
---@class OutLoudSettingsCheckbox : CheckButton
---@field Init fun(self: OutLoudSettingsCheckbox, value: boolean, initTooltip?: function)
---@field SetValue fun(self: OutLoudSettingsCheckbox, value: boolean)
---@field RegisterCallback fun(self: OutLoudSettingsCheckbox, event: string, callback: function, owner: table)
---@field HoverBackground Texture
function SettingsPage:CreateCheckbox(anchor, labelText, getValue, setValue)
    local button = CreateFrame("CheckButton", nil, self.Content, "SettingsCheckboxTemplate")
    ---@cast button OutLoudSettingsCheckbox
    button:SetSize(self.SingleVoiceButton:GetWidth(), self.SingleVoiceButton:GetHeight())
    button:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", -21, -18)
    for _, texture in ipairs({
        button:GetNormalTexture(), button:GetPushedTexture(),
        button:GetCheckedTexture(), button:GetDisabledCheckedTexture(),
    }) do
        texture:ClearAllPoints()
        texture:SetAllPoints(button)
    end
    button:Init(getValue(), nil)
    button:SetScript("OnEnter", nil)
    button:SetScript("OnLeave", nil)
    button.HoverBackground:ClearAllPoints()
    button.HoverBackground:SetAllPoints(button)
    button.HoverBackground:SetAlpha(0)
    button.HoverBackground:Hide()
    button:RegisterCallback(SettingsCheckboxMixin.Event.OnValueChanged, function(_, value)
        setValue(value)
    end, self)
    button:SetScript("OnShow", function() button:SetValue(getValue()) end)
    local label = button:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("LEFT", button, "RIGHT", 5, 0)
    label:SetText(labelText)
    button:SetHitRectInsets(0, -(5 + label:GetStringWidth()), 0, 0)
    return button
end

function SettingsPage:CreateSourceCheckboxes(header, getter, setter, descriptionText)
    local controls, previous = {}, header
    for _, source in ipairs({
        { key = "quest", label = "Quest" }, { key = "gossip", label = "Gossip" },
        { key = "itemText", label = "Item Text" },
    }) do
        local key = source.key
        local button = self:CreateCheckbox(previous, source.label,
            function() return OutLoud.Database[getter](OutLoud.Database, key) end,
            function(value)
                OutLoud.Database[setter](OutLoud.Database, key, value)
                if setter == "SetAutoPlay" then self:RefreshAutoNarrationDelay() end
            end)
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", previous == header and 10 or 0,
            previous == header and -18 or -8)
        controls[key], previous = button, button
    end
    local description = self.Content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    description:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 21, -5)
    description:SetWidth(620)
    description:SetJustifyH("LEFT")
    description:SetJustifyV("TOP")
    description:SetWordWrap(true)
    description:SetText(descriptionText)
    return controls, description
end

function SettingsPage:CreateTTSSeparatorSoundControl(anchor)
    local setting = Enum.TtsBoolSetting.PlaySoundSeparatingChatLineBreaks
    local button = self:CreateCheckbox(anchor, "TTS Separator Sound",
        function() return C_TTSSettings.GetSetting(setting) end,
        -- WoW owns this global setting; only a user toggle writes it.
        function(value) C_TTSSettings.SetSetting(setting, value) end)
    local description = self.Content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    description:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 21, -5)
    description:SetWidth(620)
    description:SetJustifyH("LEFT")
    description:SetJustifyV("TOP")
    description:SetWordWrap(true)
    description:SetText("If you hear a short notification sound after each spoken line, disable this option to turn it off. This affects WoW's global TTS behavior.")

    self.TTSSeparatorSoundCheckbox = button
    self.TTSSeparatorSoundDescription = description
end

function SettingsPage:RefreshTTSVolume()
    local control = self.TTSVolumeSlider
    if not control then return end
    local volume = OutLoud.TTS:GetSpeechVolume()
    local enabled = volume ~= nil and C_TTSSettings and type(C_TTSSettings.SetSpeechVolume) == "function"
    self.SyncingTTSVolume = true
    control:SetValue(volume or 100)
    self.SyncingTTSVolume = false
    control:SetEnabled(enabled == true)
    self.TTSVolumeLabel:SetFontObject(enabled and GameFontNormal or GameFontDisable)
    self.TTSVolumeDescription:SetFontObject(enabled and GameFontHighlightSmall or GameFontDisableSmall)
    OutLoud:Debug("TTS volume refresh: native:", tostring(volume), "enabled:", enabled == true)
end

function SettingsPage:OnTTSVolumeChanged(value)
    if self.SyncingTTSVolume then return end
    if C_TTSSettings and type(C_TTSSettings.SetSpeechVolume) == "function"
        and OutLoud.TTS:GetSpeechVolume() ~= nil then
        -- WoW owns persistence; only a user slider change writes the native setting.
        OutLoud:Debug("TTS volume change: requested:", value)
        C_TTSSettings.SetSpeechVolume(value)
    end
    self:RefreshTTSVolume()
end

function SettingsPage:CreateTTSVolumeControl(anchor)
    local label = self.Content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", -21, -18)
    label:SetText("TTS Volume")

    local control = CreateFrame("Frame", nil, self.Content, "MinimalSliderWithSteppersTemplate")
    ---@cast control OutLoudSettingsDelaySlider
    control:SetWidth(250)
    control:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -8)
    control:Init(OutLoud.TTS:GetSpeechVolume() or 100, 0, 100, 100, {
        [control.Label.Right] = function(value) return string.format("%d%%", value) end,
    })
    control:RegisterCallback(control.Event.OnValueChanged, function(_, value)
        self:OnTTSVolumeChanged(value)
    end, self)
    control:HookScript("OnShow", function() self:RefreshTTSVolume() end)

    local description = self.Content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    description:SetPoint("TOPLEFT", control, "BOTTOMLEFT", 21, -18)
    description:SetWidth(620)
    description:SetJustifyH("LEFT")
    description:SetJustifyV("TOP")
    description:SetWordWrap(true)
    description:SetText("Adjusts narration volume. Also changes the World of Warcraft Text-to-Speech volume setting.")
    self.TTSVolumeSlider = control
    self.TTSVolumeLabel = label
    self.TTSVolumeDescription = description
    self:RefreshTTSVolume()
end

function SettingsPage:CreateReadingSection(anchor)
    local header = CreateFrame(
        "Frame",
        nil,
        self.Content,
        "SettingsListSectionHeaderTemplate"
    )

    self.ReadingHeader = header
    self:AnchorReadingSection(anchor)

    header.Title:SetText("Auto Play")

    self.AutoPlayCheckboxes, self.AutoNarrateDescription = self:CreateSourceCheckboxes(
        header, "GetAutoPlay", "SetAutoPlay", AUTO_NARRATION_DESCRIPTION)
    local autoDescription = self.AutoNarrateDescription

    local delayLabel = self.Content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    delayLabel:SetPoint("TOPLEFT", autoDescription, "BOTTOMLEFT", -21, -18)
    delayLabel:SetText("Auto Play Delay")

    -- The same native slider/stepper implementation used by Forever Settings.
    ---@class OutLoudSettingsDelaySlider : Frame
    ---@field Init fun(self: OutLoudSettingsDelaySlider, value: number, minimum: number, maximum: number, steps: number, formatters: table)
    ---@field SetValue fun(self: OutLoudSettingsDelaySlider, value: number)
    ---@field SetEnabled fun(self: OutLoudSettingsDelaySlider, enabled: boolean)
    ---@field RegisterCallback fun(self: OutLoudSettingsDelaySlider, event: string, callback: function, owner: table)
    ---@field Label table
    ---@field Event table
    local delayControl = CreateFrame("Frame", nil, self.Content, "MinimalSliderWithSteppersTemplate")
    ---@cast delayControl OutLoudSettingsDelaySlider
    delayControl:SetWidth(250)
    delayControl:SetPoint("TOPLEFT", delayLabel, "BOTTOMLEFT", 0, -8)
    local range = OutLoud.Database.AutoNarrationDelay
    delayControl:Init(OutLoud.Database:GetAutoNarrationDelay(), range.MIN, range.MAX,
        (range.MAX - range.MIN) / range.STEP, {
            [delayControl.Label.Right] = function(value)
                return string.format("%g s", value)
            end,
        })
    delayControl:RegisterCallback(delayControl.Event.OnValueChanged, function(_, value)
        if not self.SyncingAutoNarrationDelay and OutLoud.Database:HasAutoPlay() then
            OutLoud.Database:SetAutoNarrationDelay(value)
        end
    end, self)
    delayControl:HookScript("OnShow", function()
        self:RefreshAutoNarrationDelay()
    end)

    local delayDescription = self.Content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    delayDescription:SetPoint("TOPLEFT", delayControl, "BOTTOMLEFT", 21, -8)
    delayDescription:SetWidth(620)
    delayDescription:SetJustifyH("LEFT")
    delayDescription:SetJustifyV("TOP")
    delayDescription:SetWordWrap(true)
    delayDescription:SetText(AUTO_DELAY_DESCRIPTION)

    self.AutoNarrationDelaySlider = delayControl
    self.AutoNarrationDelayLabel = delayLabel
    self.AutoNarrationDelayDescription = delayDescription
    self:RefreshAutoNarrationDelay()
    local closeHeader = CreateFrame("Frame", nil, self.Content, "SettingsListSectionHeaderTemplate")
    closeHeader:SetPoint("TOPLEFT", delayDescription, "BOTTOMLEFT", -31, -24)
    closeHeader:SetPoint("TOPRIGHT", delayDescription, "BOTTOMRIGHT", 0, -24)
    closeHeader.Title:SetText("Auto Close")
    self.AutoCloseHeader = closeHeader
    self.AutoCloseCheckboxes, self.AutoCloseDescription = self:CreateSourceCheckboxes(
        closeHeader, "GetAutoClose", "SetAutoClose",
        "Stops narration and closes Talking Head when the selected source window closes. Quest includes NPC dialogues and Quest Log narration. When disabled, captured narration continues; closed items never turn pages.")
    self:CreateSpeechRateControl(self.AutoCloseDescription)
    self:CreateTTSSeparatorSoundControl(self.SpeechRateDescription)
    self:CreateTTSVolumeControl(self.TTSSeparatorSoundDescription)
    self:CreateTalkingHeadSection(self.TTSVolumeDescription)
    self:CreateSpeechFilterSection(self.ShowPortraitDescription)
end

function SettingsPage:CreateTalkingHeadSection(anchor)
    local header = CreateFrame("Frame", nil, self.Content, "SettingsListSectionHeaderTemplate")
    header:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", -31, -24)
    header:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -24)
    header.Title:SetText("Talking Head")

    local button = self:CreateCheckbox(header, "Show Portrait",
        function() return OutLoud.Database:GetShowPortrait() end,
        function(value) OutLoud.Database:SetShowPortrait(value) end)
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 10, -18)

    local description = self.Content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    description:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 21, -5)
    description:SetWidth(620)
    description:SetJustifyH("LEFT")
    description:SetJustifyV("TOP")
    description:SetWordWrap(true)
    description:SetText("Display the speaker's portrait in the Talking Head window.")
    self.ShowPortraitDescription = description
end

function SettingsPage:CreateSpeechFilterSection(anchor)
    local database = OutLoud.Database
    local header = CreateFrame("Frame", nil, self.Content, "SettingsListSectionHeaderTemplate")
    header:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", -31, -24)
    header:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -24)
    header.Title:SetText("Speech Filter")

    local enabled = self:CreateCheckbox(header, "Enable Speech Filter",
        function() return database:GetSpeechFilterEnabled() end,
        function(value) database:SetSpeechFilterEnabled(value) end)
    enabled:ClearAllPoints()
    enabled:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 10, -18)

    local description = self.Content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    description:SetPoint("TOPLEFT", enabled, "BOTTOMLEFT", 21, -5)
    description:SetWidth(620)
    description:SetJustifyH("LEFT")
    description:SetJustifyV("TOP")
    description:SetWordWrap(true)
    description:SetText("Exclude selected words from speech synthesis while keeping them visible in the original dialogue text.")

    local label = self.Content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("TOPLEFT", description, "BOTTOMLEFT", -21, -18)
    label:SetText("Filtered Words")

    -- Both templates define OnLoad. Keep the backdrop separate so the editor initializes its scroll view.
    local field = CreateFrame("Frame", nil, self.Content, "BackdropTemplate")
    field:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -8)
    field:SetSize(620, 84)
    field:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    field:SetBackdropColor(0, 0, 0, 0.45)
    field:SetBackdropBorderColor(0.35, 0.35, 0.35, 1)

    local editor = CreateFrame("Frame", nil, field, "ScrollingEditBoxTemplate")
    editor:SetAllPoints(field)
    editor:EnableMouse(true)
    editor:SetTextInsets(8, 8, 6, 6)
    editor:SetText(database:GetFilteredWords())
    editor:HookScript("OnShow", function()
        editor:SetText(database:GetFilteredWords())
    end)
    editor:RegisterCallback("OnTextChanged", function(_, editBox)
        local words = editBox:GetText()
        if words ~= database:GetFilteredWords() then database:SetFilteredWords(words) end
    end, self)

    local reset = CreateFrame("Button", nil, self.Content, "UIPanelButtonTemplate")
    reset:SetSize(128, 22)
    reset:SetPoint("TOPLEFT", field, "BOTTOMLEFT", 0, -8)
    reset:SetText("Restore Defaults")
    reset:SetScript("OnClick", function()
        database:SetFilteredWords(nil)
        editor:SetText(database:GetFilteredWords())
    end)

    local ellipses = self:CreateCheckbox(reset, "Replace Ellipses with Commas",
        function() return database:GetReplaceEllipsesWithCommas() end,
        function(value) database:SetReplaceEllipsesWithCommas(value) end)
    ellipses:ClearAllPoints()
    ellipses:SetPoint("TOPLEFT", reset, "BOTTOMLEFT", 0, -18)

    local ellipsisDescription = self.Content:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    ellipsisDescription:SetPoint("TOPLEFT", ellipses, "BOTTOMLEFT", 21, -5)
    ellipsisDescription:SetWidth(620)
    ellipsisDescription:SetJustifyH("LEFT")
    ellipsisDescription:SetJustifyV("TOP")
    ellipsisDescription:SetWordWrap(true)
    ellipsisDescription:SetText("Replace ellipses with commas in synthesized speech while preserving the original dialogue text.")

    self.SpeechFilterDescription = description
    self.FilteredWordsField = field
    self.EllipsisDescription = ellipsisDescription
end
