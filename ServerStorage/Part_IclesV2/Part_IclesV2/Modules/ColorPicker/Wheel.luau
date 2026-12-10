--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ColorPicker/Wheel  -  a colour wheel and the darkness slider beside it, for the picker and the
    colour over life editor outside Classic (ViewWheel, ViewStops).
      Wheel.new(parent, diameterOf, onChange, centred) -> wheel, or nil where it cannot be drawn
        diameterOf(room): the diameter for the row's width, asked again whenever the row resizes
        centred: wheel and slider sit in the middle of a row as wide as the parent
        wheel.frame; wheel:set(h, s, v) without onChange; wheel:get() -> h, s, v; wheel:destroy()
      Wheel.makeMarker(parent, width, height, round) -> frame: a marker that reads on any colour;
        its BackgroundColor3 is the colour shown, its "Outline" the dark ring
      onChange(h, s, v) runs at every drag step. Hue goes clockwise from red at the right, saturation
      from white at the centre to full at the rim; the slider sets value and darkens the wheel with it.
      Shift while dragging moves a quarter as far.
    The picture is drawn once into an EditableImage (Roblox gradients are linear only) and shared by
    every wheel; when one cannot be made, Wheel.new returns nil and the caller keeps its other picker.
]]

local AssetService = game:GetService("AssetService")
local UserInputService = game:GetService("UserInputService")
local UIBuilder = script.Parent.Parent.UIBuilder
local W = require(UIBuilder.Widgets)

local Wheel = {}
Wheel.__index = Wheel

-- The picture's side in pixels: sharp at the largest wheel the modes draw.
local RESOLUTION = 256
local SLIDER_WIDTH = 22
local GAP = 12
-- How far a Shift-drag moves for the pointer's travel.
local FINE = 0.25
local RING = 16
local THUMB_HEIGHT = 12

local picture = nil

-- Hue around, saturation outward, at full value; the rim anti-aliased over one pixel.
local function drawPicture()
    local made, image = pcall(function()
        return AssetService:CreateEditableImage({ Size = Vector2.new(RESOLUTION, RESOLUTION) })
    end)
    if not made or not image then
        return nil
    end
    local pixels = buffer.create(RESOLUTION * RESOLUTION * 4)
    local half = RESOLUTION / 2
    for y = 0, RESOLUTION - 1 do
        for x = 0, RESOLUTION - 1 do
            local dx = (x + 0.5 - half) / half
            local dy = (y + 0.5 - half) / half
            local radius = math.sqrt(dx * dx + dy * dy)
            local alpha = math.clamp((1 - radius) * half + 0.5, 0, 1)
            if alpha > 0 then
                local color = Color3.fromHSV((math.atan2(dy, dx) / (2 * math.pi)) % 1, math.min(radius, 1), 1)
                local index = (y * RESOLUTION + x) * 4
                buffer.writeu8(pixels, index, math.floor(color.R * 255 + 0.5))
                buffer.writeu8(pixels, index + 1, math.floor(color.G * 255 + 0.5))
                buffer.writeu8(pixels, index + 2, math.floor(color.B * 255 + 0.5))
                buffer.writeu8(pixels, index + 3, math.floor(alpha * 255 + 0.5))
            end
        end
    end
    local wrote = pcall(function()
        image:WritePixelsBuffer(Vector2.zero, Vector2.new(RESOLUTION, RESOLUTION), pixels)
    end)
    if not wrote then
        image:Destroy()
        return nil
    end
    return image
end

local function circle(frame)
    W.addCorner(frame, UDim.new(0.5, 0))
    return frame
end

local makeMarker = W.makeMarker

Wheel.makeMarker = makeMarker

function Wheel.new(parent, diameterOf, onChange, centred)
    picture = picture or drawPicture()
    if not picture then
        return nil
    end
    local self = setmetatable({ _h = 0, _s = 0, _v = 1, _connections = {} }, Wheel)

    local frame = Instance.new("Frame")
    frame.Name = "Wheel"
    frame.BackgroundTransparency = 1
    local holder = nil
    if centred then
        holder = Instance.new("Frame")
        holder.Name = "Wheel"
        holder.BackgroundTransparency = 1
        holder.Parent = parent
        frame.Name = "Body"
        frame.AnchorPoint = Vector2.new(0.5, 0)
        frame.Position = UDim2.fromScale(0.5, 0)
        frame.Parent = holder
    else
        frame.Parent = parent
    end
    self.frame = holder or frame

    local disc = Instance.new("ImageLabel")
    disc.Name = "Disc"
    disc.BackgroundTransparency = 1
    disc.ImageContent = Content.fromObject(picture)
    disc:SetAttribute("_noColorRemap", true)
    disc.Parent = frame
    -- Darker as the value falls: black over the picture, as clear as the value is high.
    local shade = circle(Instance.new("Frame"))
    shade.Name = "Shade"
    shade.BackgroundColor3 = Color3.new(0, 0, 0)
    shade.BorderSizePixel = 0
    shade.Size = UDim2.fromScale(1, 1)
    shade.ZIndex = 2
    shade:SetAttribute("_noColorRemap", true)
    shade.Parent = disc
    self._shade = shade
    self._ring = makeMarker(disc, RING, RING, true)

    local slider = Instance.new("Frame")
    slider.Name = "Darkness"
    slider.BackgroundColor3 = Color3.new(1, 1, 1)
    slider.BorderSizePixel = 0
    slider:SetAttribute("_noColorRemap", true)
    slider.Size = UDim2.new(0, SLIDER_WIDTH, 1, 0)
    slider.Parent = frame

    -- The diameter comes from the room the panel has, not from the layout's numbers, so
    -- it is written here whenever that room changes.
    local diameter = nil
    local row = holder or parent
    local function fit()
        local wanted = math.floor(diameterOf(row.AbsoluteSize.X / W._getScale(row)))
        if wanted == diameter then
            return
        end
        diameter = wanted
        frame.Size = UDim2.fromOffset(wanted + GAP + SLIDER_WIDTH, wanted)
        if holder then
            holder.Size = UDim2.new(1, 0, 0, wanted)
        end
        disc.Size = UDim2.fromOffset(wanted, wanted)
        slider.Position = UDim2.fromOffset(wanted + GAP, 0)
    end
    fit()
    table.insert(self._connections, row:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
    W.addCorner(slider)
    local ramp = Instance.new("UIGradient")
    ramp.Rotation = 90
    ramp.Parent = slider
    self._ramp = ramp
    self._thumb = makeMarker(slider, SLIDER_WIDTH + 8, THUMB_HEIGHT, false)

    -- Drags: absolute where the press lands, a quarter of the pointer's travel with Shift
    -- held.
    local dragging = nil
    local last = nil
    local function fine()
        return UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
    end
    local function dragTo(position)
        if dragging == "disc" then
            local centre = disc.AbsolutePosition + disc.AbsoluteSize / 2
            local radius = disc.AbsoluteSize.X / 2
            local offset
            if fine() and last then
                local at = Vector2.new(math.cos(self._h * 2 * math.pi), math.sin(self._h * 2 * math.pi))
                    * self._s
                    * radius
                offset = at + (position - last) * FINE
            else
                offset = position - centre
            end
            self._h = (math.atan2(offset.Y, offset.X) / (2 * math.pi)) % 1
            self._s = math.min(offset.Magnitude / math.max(radius, 1), 1)
        elseif dragging == "slider" then
            -- The thumb's centre travels the slider less half a thumb at each end.
            local half = THUMB_HEIGHT / 2 * W._getScale(slider)
            local travel = math.max(slider.AbsoluteSize.Y - half * 2, 1)
            if fine() and last then
                self._v = math.clamp(self._v - (position.Y - last.Y) * FINE / travel, 0, 1)
            else
                self._v = math.clamp(1 - (position.Y - slider.AbsolutePosition.Y - half) / travel, 0, 1)
            end
        end
        last = position
        self:_show()
        onChange(self._h, self._s, self._v)
    end
    local function begin(kind)
        return function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = kind
                last = nil
                dragTo(Vector2.new(input.Position.X, input.Position.Y))
            end
        end
    end
    local discButton = Instance.new("TextButton")
    discButton.Name = "DiscInput"
    discButton.BackgroundTransparency = 1
    discButton.Text = ""
    discButton.Size = UDim2.fromScale(1, 1)
    discButton.ZIndex = 5
    discButton.Parent = disc
    local sliderButton = discButton:Clone()
    sliderButton.Name = "DarknessInput"
    sliderButton.Size = UDim2.new(1, 8, 1, 0)
    sliderButton.Position = UDim2.fromOffset(-4, 0)
    sliderButton.Parent = slider
    table.insert(self._connections, discButton.InputBegan:Connect(begin("disc")))
    table.insert(self._connections, sliderButton.InputBegan:Connect(begin("slider")))
    table.insert(
        self._connections,
        UserInputService.InputChanged:Connect(function(input)
            if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
                dragTo(Vector2.new(input.Position.X, input.Position.Y))
            end
        end)
    )
    table.insert(
        self._connections,
        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = nil
            end
        end)
    )
    self:_show()
    return self
end

-- The ring, the shade, the slider's ramp and its thumb for the colour held.
function Wheel:_show()
    local angle = self._h * 2 * math.pi
    local reach = self._s * 0.5
    self._ring.Position = UDim2.fromScale(0.5 + math.cos(angle) * reach, 0.5 + math.sin(angle) * reach)
    local color = Color3.fromHSV(self._h, self._s, self._v)
    self._ring.BackgroundColor3 = color
    self._shade.BackgroundTransparency = self._v
    self._ramp.Color = ColorSequence.new(Color3.fromHSV(self._h, self._s, 1), Color3.new(0, 0, 0))
    self._thumb.Position = UDim2.new(0.5, 0, 1 - self._v, (self._v - 0.5) * THUMB_HEIGHT)
    self._thumb.BackgroundColor3 = color
end

function Wheel:set(h, s, v)
    self._h, self._s, self._v = h, s, v
    self:_show()
end

function Wheel:get()
    return self._h, self._s, self._v
end

function Wheel:destroy()
    for _, connection in ipairs(self._connections) do
        connection:Disconnect()
    end
    self._connections = {}
    self.frame:Destroy()
end

return Wheel
