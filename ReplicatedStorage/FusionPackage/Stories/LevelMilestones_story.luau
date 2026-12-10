local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    ScreenGui = require(Package.Components.Base.ScreenGui),
    LevelMilestones = require(Package.Components.Menu.LevelMilestones),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local playerData = peek(Dependencies.PlayerData)
    playerData.Level = 15
    playerData.LevelMilestones = {
        Claimed = {
            ["Level5"] = true,
            ["Level10"] = true
        }
    }

    Dependencies.Information.LevelMilestones = require(ReplicatedStorage.Shared.Information.LevelMilestones)

    scope:ScreenGui({
        ClipToDeviceSafeArea = false,
        ScreenInsets = Enum.ScreenInsets.None,
        Parent = target,

        [Children] = scope:LevelMilestones({})
    })

    scope:TooltipController({})

    scope:BindAction("ClaimLevelMilestone", function(level: number)
        playerData.LevelMilestones.Claimed[`Level{level}`] = true
        Dependencies.PlayerData:set(playerData)
    end)

    return function()
        scope:doCleanup()
    end
end
