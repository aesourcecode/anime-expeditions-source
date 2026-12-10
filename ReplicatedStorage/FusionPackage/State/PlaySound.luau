local PluginGuiService = game:GetService("PluginGuiService")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Package = script:FindFirstAncestor("FusionPackage")
local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local Sounds = require(Package.Sounds)

local isRunning = RunService:IsRunning()
local random = Random.new()

return function(scope: Fusion.Scope, name: string, pitchRange: number?, destroyWithScope: boolean?): Sound?
    local newSound: Sound? = Sounds[name]
    if newSound then
        local sfxVolume = Actions.GetSettingValue("SoundVolume")
        if sfxVolume then
            newSound.Volume *= sfxVolume
        end
        if pitchRange then
            newSound.PlaybackSpeed += random:NextNumber(pitchRange * -1, pitchRange)
        end

        if isRunning then
            newSound.Parent = SoundService
            newSound:Play()
        else
            newSound.Volume *= 0.25
            newSound.Parent = PluginGuiService:FindFirstChild("UILabs")
            newSound:Play()
        end

        if destroyWithScope then
            table.insert(scope, newSound)
        end
        table.insert(
            scope,
            task.delay(newSound.TimeLength + 10, function()
                newSound:Destroy()
            end)
        )
    else
        warn(`Unknown Sound: {name}`)
    end
    return newSound
end
