--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    StoreChannel  -  where this copy of the plugin came from. The Creator Store delivers its own
    updates; a copy from anywhere else (the last GitHub release, `release.js final`) shows a banner
    once a Studio session that points to the store page.
      StoreChannel.NAME            "store"; `release.js final` writes "github" into its build
      StoreChannel.STORE_URL       the plugin's Creator Store page; `release.js final` refuses it empty
      StoreChannel.STORE_NAME      its name there, to search the Toolbox by
      StoreChannel.showStoreLink(frame, label)  what "Open store page" does to the banner (checks call it)
      StoreChannel.notify(plugin)  outside the store: the banner, once a session
      StoreChannel.farewell(since) outside the store, when the store copy runs here too (SettingsHandoff):
                                   a thank-you in the banner's place; `since` the first start (os.time)
      StoreChannel.clear()         removes the banner (also one a v45 updater left)
]]

local CoreGui = game:GetService("CoreGui")

local CopyText = require(script.Parent.CopyText)

local StoreChannel = {}

-- server/release.js finds and rewrites these two lines: keep their shape.
StoreChannel.NAME = "github"
StoreChannel.STORE_URL = "https://create.roblox.com/store/asset/78969824830970/Qwinkles-Particles-2"
StoreChannel.STORE_NAME = "Qwinkle's Particles 2"

-- The name the v45 updater gave its banner, so one sweep clears either.
local BANNER_NAME = "PartIclesUpdate"
-- The thank-you's own: the store copy clears the banner above at every build.
local FAREWELL_NAME = "PartIclesFarewell"
local BANNER_COLOR = Color3.fromRGB(45, 85, 140)
local MESSAGE =
    "Part-Icles has moved to the Creator Store. Install it from there, then delete this copy from your Plugins folder."
local STORE_LINK = 'Search "%s" in Studio\'s Toolbox, or press Ctrl+C to copy its page for your browser:'
local FAREWELL =
    "Thank you for every effect you made with this copy%s. Everything came with you to the Store version, so this one can rest now. You can delete it from your Plugins folder whenever you are ready."

local _shownThisSession = false

function StoreChannel.clear()
    local existing = CoreGui:FindFirstChild(BANNER_NAME)
    if existing then
        existing:Destroy()
    end
end

local function makeButton(frame, text, width, right)
    local button = Instance.new("TextButton")
    button.BackgroundTransparency = 1
    button.Text = text
    button.TextColor3 = Color3.fromRGB(205, 225, 255)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 11
    button.Size = UDim2.new(0, width, 1, 0)
    button.Position = UDim2.new(1, -right, 0, 0)
    button.Parent = frame
    return button
end

-- A bar named `name` across the top of the 3D view: the message on `lines` lines, then
-- the buttons, each { text, width, onPress, stays }; a press closes the bar unless the
-- button `stays`. onPress(frame, label) may change the bar. Returns the frame and the
-- label.
local function showBanner(name, message, lines, buttons)
    StoreChannel.clear()
    local previous = CoreGui:FindFirstChild(name)
    if previous then
        previous:Destroy()
    end
    local banner = Instance.new("ScreenGui")
    banner.Name = name
    banner.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local frame = Instance.new("Frame")
    frame.BackgroundColor3 = BANNER_COLOR
    frame.BackgroundTransparency = 0.1
    frame.BorderSizePixel = 0
    frame.Size = UDim2.new(1, 0, 0, 16 + 16 * lines)
    frame.Parent = banner

    local buttonsWidth = 30
    for _, button in ipairs(buttons) do
        buttonsWidth += button[2]
    end
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.new(1, -buttonsWidth, 1, 0)
    label.Position = UDim2.new(0, 12, 0, 0)
    label.Text = message
    label.TextWrapped = lines > 1
    label.TextColor3 = Color3.new(1, 1, 1)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.Parent = frame

    local right = 10
    for index = #buttons, 1, -1 do
        local text, width, onPress, stays = buttons[index][1], buttons[index][2], buttons[index][3], buttons[index][4]
        right += width
        local button = makeButton(frame, text, width, right)
        button.Activated:Connect(function()
            if onPress then
                onPress(frame, label)
            end
            if not stays then
                banner:Destroy()
            end
        end)
    end

    banner.Parent = CoreGui
    return frame, label
end

-- "Open store page": a plugin cannot open a web page (CopyText), so the bar names the
-- store copy to search the Toolbox for and shows its page selected for Ctrl+C under that.
function StoreChannel.showStoreLink(frame, label)
    label.Text = string.format(STORE_LINK, StoreChannel.STORE_NAME)
    label.TextWrapped = false
    label.Size = UDim2.new(label.Size.X.Scale, label.Size.X.Offset, 0, 24)
    frame.Size = UDim2.new(1, 0, 0, 56)
    local box = frame:FindFirstChild("StoreLink")
    if not box then
        box = Instance.new("TextBox")
        box.Name = "StoreLink"
        box.BackgroundColor3 = Color3.fromRGB(25, 50, 90)
        box.BorderSizePixel = 0
        box.Text = StoreChannel.STORE_URL
        box.TextEditable = false
        box.ClearTextOnFocus = false
        box.TextColor3 = Color3.new(1, 1, 1)
        box.Font = Enum.Font.Gotham
        box.TextSize = 12
        box.TextXAlignment = Enum.TextXAlignment.Left
        box.Size = UDim2.new(label.Size.X.Scale, label.Size.X.Offset, 0, 22)
        box.Position = UDim2.new(0, 12, 0, 26)
        Instance.new("UIPadding", box).PaddingLeft = UDim.new(0, 6)
        box.Parent = frame
    end
    CopyText.select(box)
end

function StoreChannel.notify(pluginRef)
    if StoreChannel.NAME == "store" or _shownThisSession then
        return
    end
    _shownThisSession = true
    showBanner(BANNER_NAME, MESSAGE, 1, {
        { "Open store page", 110, StoreChannel.showStoreLink, true },
        { "Dismiss", 60, nil }
    })
end

function StoreChannel.farewell(since)
    if StoreChannel.NAME == "store" then
        return
    end
    local when = ""
    if type(since) == "number" then
        -- "4 March 2026": the day without its leading zero.
        when = " since " .. string.gsub(os.date("%d %B %Y", since), "^0", "")
    end
    showBanner(FAREWELL_NAME, string.format(FAREWELL, when), 2, { { "Goodbye", 70, nil } })
end

return StoreChannel
