--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ColorGradientEditor CodeIO Mixin  -  gradient <-> Luau code string bridge.
    _openCodePopup() shows the current gradient as a `ColorSequence.new({...})` constructor (select-all
    focused for Ctrl+C) with an Import button that parses the same form back into stops.
]]

local Widgets = require(script.Parent.Parent.UIBuilder.Widgets)

return function(ColorGradientEditor)
    local function rgb(c)
        return math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255)
    end

    -- Serialize what Apply would write (sorted, clamped) so exported code matches applied
    -- output.
    function ColorGradientEditor:_csToCodeString()
        local cs = self._stopsToCS(self._stops)
        local lines = {}
        for _, kp in ipairs(cs.Keypoints) do
            local r, g, b = rgb(kp.Value)
            table.insert(
                lines,
                string.format("\tColorSequenceKeypoint.new(%.4g, Color3.fromRGB(%d, %d, %d)),", kp.Time, r, g, b)
            )
        end
        return "ColorSequence.new({\n" .. table.concat(lines, "\n") .. "\n})"
    end

    -- Parse `ColorSequenceKeypoint.new(t, Color3.fromRGB(r, g, b))` (or Color3.new /
    -- fromHSV) entries out of pasted code.
    function ColorGradientEditor:_parseCodeString(text)
        local stops = {}
        for t, ctor, args in
            text:gmatch("ColorSequenceKeypoint%.new%s*%(%s*([%d%.%-]+)%s*,%s*Color3%.(%w+)%s*%(([^%)]*)%)")
        do
            local nums = {}
            for token in args:gmatch("[^,]+") do
                table.insert(nums, tonumber((token:gsub("%s", ""))))
            end
            local time = tonumber(t)
            if not time or not nums[1] or not nums[2] or not nums[3] then
                return nil, "Unreadable keypoint"
            end
            local color
            if ctor == "fromRGB" then
                color = Color3.fromRGB(nums[1], nums[2], nums[3])
            elseif ctor == "new" then
                color = Color3.new(nums[1], nums[2], nums[3])
            elseif ctor == "fromHSV" then
                color = Color3.fromHSV(nums[1], nums[2], nums[3])
            else
                return nil, "Unsupported Color3 constructor: " .. ctor
            end
            table.insert(stops, { time = math.clamp(time, 0, 1), color = color })
        end
        if #stops < 2 then
            return nil, "Need at least 2 keypoints"
        end
        if #stops > ColorGradientEditor.MOST_STOPS then
            return nil, "A ColorSequence holds at most " .. ColorGradientEditor.MOST_STOPS .. " keypoints"
        end
        table.sort(stops, function(a, b)
            return a.time < b.time
        end)
        stops[1].time = 0
        stops[#stops].time = 1
        return stops
    end

    -- Code read into the stops, drawn and previewed: true, or false and why not.
    function ColorGradientEditor:_loadCodeString(text)
        local stops, why = self:_parseCodeString(text)
        if not stops then
            return false, why or "Couldn't parse code"
        end
        self._stops = stops
        self._selectedIndex = nil
        self:_showLoaded()
        self:_firePreview()
        return true
    end

    -- Classic's popup Import.
    function ColorGradientEditor:_importCodeString(text)
        local loaded, why = self:_loadCodeString(text)
        if not loaded then
            self._codeHint.Text = why
            return
        end
        self._codePopup.Visible = false
    end

    function ColorGradientEditor:_buildCodePopup()
        local T = self._T
        local popup = Instance.new("Frame")
        popup.Name = "CodePopup"
        popup.BackgroundColor3 = T.BlobBg
        popup.BackgroundTransparency = 0
        popup.Size = UDim2.new(1, 0, 1, -24)
        popup.Position = UDim2.new(0, 0, 0, 22)
        popup.ZIndex = 18
        popup.Visible = false
        popup.Parent = self._panel
        Widgets.addCorner(popup)
        Widgets.addStroke(popup)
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
        box.Size = UDim2.new(1, -8, 1, -30)
        box.Position = UDim2.new(0, 4, 0, 4)
        box.Text = ""
        box.ZIndex = 19
        box.Parent = popup
        local function footBtn(name, text, color, xOff)
            local b = Instance.new("TextButton")
            b.Name = name
            b.BackgroundColor3 = T.BlobBg
            b.BackgroundTransparency = T.BlobAlpha
            b.Text = text
            b.TextColor3 = color
            b.Font = T.Font
            b.TextSize = 9
            b.Size = UDim2.new(0, 50, 0, 18)
            b.Position = UDim2.new(1, xOff, 1, -22)
            b.BorderSizePixel = 0
            b.ZIndex = 19
            b.Parent = popup
            Widgets.addCorner(b, UDim.new(0, 3))
            Widgets.addStroke(b)
            return b
        end
        local importBtn = footBtn("Import", "Import", T.Green, -54)
        local closeBtn = footBtn("CloseCode", "Close", T.DarkGold, -108)
        local hint = Instance.new("TextLabel")
        hint.Name = "Hint"
        hint.BackgroundTransparency = 1
        hint.Text = "Ctrl+C to copy  -  paste code, then Import"
        hint.TextColor3 = T.DarkGold
        hint.Font = T.Font
        hint.TextSize = 8
        hint.TextXAlignment = Enum.TextXAlignment.Left
        hint.Size = UDim2.new(1, -116, 0, 18)
        hint.Position = UDim2.new(0, 4, 1, -22)
        hint.ZIndex = 19
        hint.Parent = popup
        table.insert(
            self._conns,
            importBtn.Activated:Connect(function()
                self:_importCodeString(box.Text)
            end)
        )
        table.insert(
            self._conns,
            closeBtn.Activated:Connect(function()
                popup.Visible = false
            end)
        )
        self._codePopup = popup
        self._codeBox = box
        self._codeHint = hint
    end

    function ColorGradientEditor:_openCodePopup()
        if not self._codePopup then
            self:_buildCodePopup()
        end
        if self._codePopup.Visible then
            self._codePopup.Visible = false
            return
        end
        self._codeHint.Text = "Ctrl+C to copy  -  paste code, then Import"
        self._codeBox.Text = self:_csToCodeString()
        self._codePopup.Visible = true
        self._codeBox:CaptureFocus()
        self._codeBox.SelectionStart = 1
        self._codeBox.CursorPosition = #self._codeBox.Text + 1
    end
end
