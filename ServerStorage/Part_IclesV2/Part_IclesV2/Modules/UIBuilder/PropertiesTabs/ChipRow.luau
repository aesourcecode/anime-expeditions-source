--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ChipRow  -  a strip of the tool deck's tab chips that wraps onto further lines. Chips are placed by
    hand from measured text widths, so the strip's height is known at layout: the Properties tabs size
    the panel from it in the same step.
    ChipRow.new(W, parent, onPick, metrics) -> row; onPick(key) runs on a click
      metrics                    optional { Height, Padding, Gap, Justify } instead of W.chipMetrics();
                                 Justify stretches every line but the last to the full width
      .frame                     the strip; the owner positions it, :layout sets its height
      :setChips(list)            list = { { key = , text = }, ... } in display order
      :setActive(key)            lights that chip
      :layout(width) -> height   places the chips in lines no wider than `width` (view units)
      :repaint()                 theme colours
    Chips are W.makeChip buttons, reused and never destroyed: makeChip registers each chip's stroke
    with the themed list for the life of the UI.
]]

local ChipRow = {}
ChipRow.__index = ChipRow

function ChipRow.new(W, parent, onPick, metrics)
    local self = setmetatable({}, ChipRow)

    local frame = Instance.new("Frame")
    frame.Name = "Chips"
    frame.BackgroundTransparency = 1
    frame.Size = UDim2.new(1, 0, 0, 0)
    frame.Parent = parent

    self.frame = frame
    self._W = W
    self._metrics = metrics
    self._onPick = onPick
    self._buttons = {}
    self._chips = {}
    self._activeKey = nil
    return self
end

function ChipRow:_button(index)
    local button = self._buttons[index]
    if button then
        return button
    end
    button = self._W.makeChip("Chip" .. index, self.frame, "")
    button.AutomaticSize = Enum.AutomaticSize.None
    if self._metrics then
        -- makeChip rounded the chip for the deck's height.
        local corner = button:FindFirstChildOfClass("UICorner")
        if corner then
            self._W.lay(corner, "CornerRadius", function()
                return UDim.new(0, self._metrics.Height / 2)
            end)
        end
    end
    button.Activated:Connect(function()
        local chip = self._chips[index]
        if chip then
            self._onPick(chip.key)
        end
    end)
    self._buttons[index] = button
    return button
end

function ChipRow:setChips(list)
    self._chips = list
    for index, chip in ipairs(list) do
        local button = self:_button(index)
        button.Text = chip.text
        button.Visible = true
    end
    for index = #list + 1, #self._buttons do
        self._buttons[index].Visible = false
    end
    self:repaint()
end

function ChipRow:setActive(key)
    self._activeKey = key
    self:repaint()
end

function ChipRow:repaint()
    for index, chip in ipairs(self._chips) do
        self._W.paintChip(self._buttons[index], chip.key == self._activeKey)
    end
end

function ChipRow:layout(width)
    local metrics = self._metrics or self._W.chipMetrics()

    -- Chips at their text's width, broken into lines no wider than `width`.
    local lines = {}
    local line = { used = 0 }
    for index, chip in ipairs(self._chips) do
        local button = self._buttons[index]
        local textWidth = self._W.chipTextWidth(button, chip.text)
        local chipWidth = math.min(math.ceil(textWidth) + metrics.Padding, width)
        if #line > 0 and line.used + metrics.Gap + chipWidth > width then
            table.insert(lines, line)
            line = { used = 0 }
        end
        if #line > 0 then
            line.used += metrics.Gap
        end
        table.insert(line, { button = button, width = chipWidth })
        line.used += chipWidth
    end
    if #line > 0 then
        table.insert(lines, line)
    end

    local y = 0
    for lineIndex, entries in ipairs(lines) do
        local spare = 0
        if metrics.Justify and lineIndex < #lines then
            spare = (width - entries.used) / #entries
        end
        local x = 0
        for _, entry in ipairs(entries) do
            local left = math.floor(x + 0.5)
            local right = math.floor(x + entry.width + spare + 0.5)
            entry.button.Position = UDim2.new(0, left, 0, y)
            entry.button.Size = UDim2.new(0, right - left, 0, metrics.Height)
            x += entry.width + spare + metrics.Gap
        end
        y += metrics.Height + metrics.Gap
    end

    local height = 0
    if #lines > 0 then
        height = y - metrics.Gap
    end
    self.frame.Size = UDim2.new(1, 0, 0, height)
    return height
end

return ChipRow
