--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    UISound  -  the theme's UI sounds: a click on any button of the plugin UI, a toggle switched, a
    panel opened or closed, the pointer over a button. Played as Sounds under the plugin's audio
    widget (Part/VisualHost.getEditAudioHost, a DockWidgetPluginGui): Studio plays a plugin's Sounds
    in edit mode reliably only there. Without that widget (a game) no sound is made.
      UISound.watch(screenGui, themed)  listens to that UI while the theme's sounds are on: every
                                        GuiButton (a toggle, one with `IsOn`, sounds `toggle`), the
                                        panels of `themed` (`Visible`), and what is added later
      UISound.refresh()                 the theme changed: sounds, volume and listening follow it
      UISound.play(event)               plays an event's sound now (ThemeSchema.SOUND_EVENTS)
    A click and a toggle answer Activated, which only the user's input fires. Off (the default)
    nothing listens. One event sounds once a frame at most; a sound not loaded yet is skipped. The
    Sounds live under the widget: never in the place, never saved.
]]

local C = require(script.Parent.Constants)
local ThemeSchema = require(script.Parent.ThemeSchema)
local InstanceMap = require(script.Parent.Parent.Part.InstanceMap)
local VisualHost = require(script.Parent.Parent.Part.VisualHost)
local T = C.T

local UISound = {}

local screen = nil
local themedLists = nil
-- The theme's Sounds, under the audio widget.
local folder = nil
local players = {}
local lastPlayed = {}
-- Widget -> its listening connections; a destroyed widget's go with it.
local hooked = InstanceMap.new()
local addedConnection = nil

local function setting(field)
    return ThemeSchema.value(T.Doc, "sound." .. field)
end

-- What a sound setting plays: Studio's own file for a name, else the asset id itself.
local function assetOf(value)
    return ThemeSchema.SOUND_FILES[value] or value
end

local function dropPlayers()
    for event, player in pairs(players) do
        player:Destroy()
        players[event] = nil
    end
    if folder then
        folder:Destroy()
        folder = nil
    end
end

-- One Sound per event with a sound, loading ahead so a click is heard at once.
local function buildPlayers()
    dropPlayers()
    local host = VisualHost.getEditAudioHost()
    if not host then
        return
    end
    folder = Instance.new("Folder")
    folder.Name = "_UISounds"
    folder.Archivable = false
    folder.Parent = host
    local volume = setting("volume") / 100
    for _, event in ipairs(ThemeSchema.SOUND_EVENTS) do
        local value = setting(event)
        if value ~= "" then
            local player = Instance.new("Sound")
            player.Name = event
            player.SoundId = assetOf(value)
            player.Volume = volume
            player.Parent = folder
            players[event] = player
        end
    end
end

function UISound.play(event)
    local player = players[event]
    if not player or not player.IsLoaded then
        return
    end
    local now = os.clock()
    if lastPlayed[event] and now - lastPlayed[event] < 1 / 60 then
        return
    end
    lastPlayed[event] = now
    player.TimePosition = 0
    player:Play()
end

-- A button sounds on a press (a toggle's as `toggle`, told by IsOn at the press, as it is
-- set after parenting) and on the pointer coming over it.
local function hook(inst)
    if hooked:get(inst) or not inst:IsA("GuiButton") then
        return
    end
    hooked:set(inst, {
        inst.Activated:Connect(function()
            UISound.play(inst:GetAttribute("IsOn") ~= nil and "toggle" or "click")
        end),
        inst.MouseEnter:Connect(function()
            UISound.play("hover")
        end)
    })
end

local function hookPanel(panel)
    if hooked:get(panel) then
        return
    end
    hooked:set(panel, {
        panel:GetPropertyChangedSignal("Visible"):Connect(function()
            UISound.play(panel.Visible and "open" or "close")
        end)
    })
end

local function unhookAll()
    for _, connections in pairs(hooked.values) do
        for _, connection in ipairs(connections) do
            connection:Disconnect()
        end
    end
    hooked:clear()
    if addedConnection then
        addedConnection:Disconnect()
        addedConnection = nil
    end
end

local function listen()
    if addedConnection or not screen then
        return
    end
    for _, desc in ipairs(screen:GetDescendants()) do
        hook(desc)
    end
    for _, panel in ipairs(themedLists and themedLists.panels or {}) do
        hookPanel(panel)
    end
    addedConnection = screen.DescendantAdded:Connect(hook)
end

function UISound.refresh()
    if not screen then
        return
    end
    if setting("on") then
        buildPlayers()
        listen()
    else
        unhookAll()
        dropPlayers()
    end
end

function UISound.watch(screenGui, themed)
    unhookAll()
    dropPlayers()
    screen = screenGui
    themedLists = themed
    UISound.refresh()
end

return UISound
