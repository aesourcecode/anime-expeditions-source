local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    StageIntro = require(FusionPackage.Components.Game.StageIntro)
}

local scope = scoped(Fusion, State, Components)
local teleportData = scope:Value()
local maid = Maid.new()

scope:ScreenGui({
    Name = "StageIntro",
    ClipToDeviceSafeArea = false,
    ScreenInsets = Enum.ScreenInsets.None,
    DisplayOrder = 20,

    [Children] = {
        scope:Computed(function(use, scope: typeof(scope))
            if use(teleportData) then
                return scope:StageIntro({
                    TeleportData = teleportData,

                    OnClose = function()
                        teleportData:set(nil)
                    end
                })
            end
        end)
    }
})

Nodes.SHOW_STAGE_INTRO:Connect(function(newData)
    teleportData:set(newData)

    maid.Delay = task.delay(4, function()
        teleportData:set(nil)
    end)
end)
