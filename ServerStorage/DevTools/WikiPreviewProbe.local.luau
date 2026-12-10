-- ServerStorage.DevTools.WikiPreviewProbe (LocalScript). Clone into Ricky's PlayerGui
-- during a Testing playtest. Opens the wiki Display Asset view for an asset with player
-- preview options, for screenshots.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if Players.LocalPlayer.UserId ~= 1148018991 then
    return
end

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local ViewAsset = require(FusionPackage.Components.Prompts.ViewAsset)

local current

local show = Instance.new("BindableFunction")
show.Name = "Show"
show.Parent = script

local close = Instance.new("BindableFunction")
close.Name = "Close"
close.Parent = script

local function cleanup()
    if current then
        Fusion.doCleanup(current)
        current = nil
    end
end

show.OnInvoke = function(asset: string, options: { [string]: any }?): (boolean, unknown)
    cleanup()
    current = Fusion.scoped(Fusion)

    local props = {
        Data = { Asset = asset },
        PlayerPreview = true,
        Settings = true,
        Interface = true,
        GreenScreen = true,
        GreenScreenColor = Color3.new(0, 0, 0),
        RarityAura = false,
        Intro = 1
    }
    for key, value in options or {} do
        props[key] = value
    end
    local ok, err = pcall(ViewAsset, current, props)
    return ok, err
end

close.OnInvoke = function()
    cleanup()
    return true
end

script.Destroying:Connect(cleanup)
