--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    CodeIO mixin: the curve as Luau code. _openCodePopup shows the curve as a
    `NumberSequence.new({...})` constructor, focused and selected for Ctrl+C, with an Import button
    that parses the same form back into keypoints.
]]

local U = require(script.Parent.Util)
local C = require(script.Parent.Constants)

return function(GraphEditor)
    -- Serializes what Apply would write, so the exported code matches the applied curve.
    function GraphEditor:_seqToCodeString()
        local seq = self:_toSeq()
        local lines = {}
        for _, kp in ipairs(seq.Keypoints) do
            if kp.Envelope > 0 then
                table.insert(
                    lines,
                    string.format("\tNumberSequenceKeypoint.new(%.4g, %.4g, %.4g),", kp.Time, kp.Value, kp.Envelope)
                )
            else
                table.insert(lines, string.format("\tNumberSequenceKeypoint.new(%.4g, %.4g),", kp.Time, kp.Value))
            end
        end
        return "NumberSequence.new({\n" .. table.concat(lines, "\n") .. "\n})"
    end

    -- `NumberSequenceKeypoint.new(t, v[, e])` entries from pasted code: a sorted keypoint
    -- array, or nil and a reason.
    function GraphEditor:_parseCodeString(text)
        local parsed = {}
        for args in text:gmatch("NumberSequenceKeypoint%.new%s*%(([^%)]+)%)") do
            local nums = {}
            for token in args:gmatch("[^,]+") do
                table.insert(nums, tonumber((token:gsub("%s", ""))))
            end
            if not nums[1] or not nums[2] then
                return nil, "Unreadable keypoint"
            end
            table.insert(parsed, {
                time = math.clamp(nums[1], 0, 1),
                value = nums[2],
                envelope = math.max(0, nums[3] or 0)
            })
        end
        if #parsed < 2 then
            return nil, "Need at least 2 keypoints"
        end
        if #parsed > C.MAX_KEYPOINTS then
            return nil, "Roblox limit: " .. C.MAX_KEYPOINTS .. " keypoints"
        end
        table.sort(parsed, function(a, b)
            return a.time < b.time
        end)
        parsed[1].time = 0
        parsed[#parsed].time = 1
        return parsed
    end

    function GraphEditor:_importCodeString(text)
        local parsed, why = self:_parseCodeString(text)
        if not parsed then
            self:_showActionPopup(why or "Couldn't parse code")
            return
        end
        self:_pushUndo()
        local s = self._state
        s.keypoints = parsed
        s.handlesEnabled = false
        self._handlesEverEnabled = false
        self:_initLinearHandles()
        local hasEnv = false
        for _, kp in ipairs(parsed) do
            if kp.envelope > 0 then
                hasEnv = true
                break
            end
        end
        if hasEnv then
            s.envelopeEnabled = true
        end
        self:_clearSelection()
        self:_hideEditPanel()
        self:_syncUIToState()
        self:_adaptRange(false)
        self:_redraw()
        self:_tryPreview()
        self._codePopup.Visible = false
        self:_showActionPopup("Imported " .. #parsed .. " keypoints")
    end

    function GraphEditor:_buildCodePopup()
        local T = self._T
        local popup, popupS = U.blob("CodePopup", self._panel, UDim2.new(0, 320, 0, 156), T)
        popup.Position = UDim2.new(0.5, -160, 0.5, -78)
        popup.ZIndex = 18
        popup.Visible = false
        table.insert(self._themeRefs.blobs, popup)
        table.insert(self._themeRefs.strokes, popupS)

        local title = Instance.new("TextLabel")
        title.Name = "Title"
        title.BackgroundTransparency = 1
        title.Text = "Sequence as code"
        title.TextColor3 = T.Gold
        title.Font = T.Font
        title.TextSize = 10
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.Size = UDim2.new(1, -12, 0, 16)
        title.Position = UDim2.new(0, 6, 0, 2)
        title.ZIndex = 19
        title.Parent = popup
        table.insert(self._themeRefs.colored, { title, "TextColor3", "Gold" })

        local box = Instance.new("TextBox")
        box.Name = "CodeBox"
        box.BackgroundColor3 = T.PanelBg
        box.TextColor3 = T.MutedGold
        box.Font = Enum.Font.Code
        box.TextSize = 9
        box.MultiLine = true
        box.TextWrapped = true
        box.ClearTextOnFocus = false
        box.TextXAlignment = Enum.TextXAlignment.Left
        box.TextYAlignment = Enum.TextYAlignment.Top
        box.Size = UDim2.new(1, -12, 1, -46)
        box.Position = UDim2.new(0, 6, 0, 20)
        box.Text = ""
        box.ZIndex = 19
        box.Parent = popup
        table.insert(self._themeRefs.panels, box)
        table.insert(self._themeRefs.colored, { box, "TextColor3", "MutedGold" })

        local importBtn, importS = U.btn("Import", popup, "Import", UDim2.new(0, 60, 0, 18), T, T.Green)
        importBtn.Position = UDim2.new(1, -66, 1, -22)
        importBtn.TextSize = 9
        importBtn.ZIndex = 19
        table.insert(self._themeRefs.blobs, importBtn)
        table.insert(self._themeRefs.strokes, importS)
        importBtn.Activated:Connect(function()
            self:_importCodeString(box.Text)
        end)

        local closeBtn, closeS = U.btn("CloseCode", popup, "Close", UDim2.new(0, 50, 0, 18), T, T.DarkGold)
        closeBtn.Position = UDim2.new(1, -122, 1, -22)
        closeBtn.TextSize = 9
        closeBtn.ZIndex = 19
        table.insert(self._themeRefs.blobs, closeBtn)
        table.insert(self._themeRefs.strokes, closeS)
        closeBtn.Activated:Connect(function()
            popup.Visible = false
        end)

        local hint = Instance.new("TextLabel")
        hint.Name = "Hint"
        hint.BackgroundTransparency = 1
        hint.Text = "Ctrl+C to copy  -  paste code here, then Import"
        hint.TextColor3 = T.DarkGold
        hint.Font = T.Font
        hint.TextSize = 8
        hint.TextXAlignment = Enum.TextXAlignment.Left
        hint.Size = UDim2.new(1, -134, 0, 18)
        hint.Position = UDim2.new(0, 6, 1, -22)
        hint.ZIndex = 19
        hint.Parent = popup
        table.insert(self._themeRefs.colored, { hint, "TextColor3", "DarkGold" })

        self._codePopup = popup
        self._codeBox = box
    end

    function GraphEditor:_openCodePopup()
        if not self._codePopup then
            self:_buildCodePopup()
        end
        if self._codePopup.Visible then
            self._codePopup.Visible = false
            return
        end
        self._codeBox.Text = self:_seqToCodeString()
        self._codePopup.Visible = true
        -- Focused with everything selected, so Ctrl+C copies at once.
        self._codeBox:CaptureFocus()
        self._codeBox.SelectionStart = 1
        self._codeBox.CursorPosition = #self._codeBox.Text + 1
    end
end
