local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    UnitSpectate = require(FusionPackage.Components.Game.UnitSpectate)
}

local scope = scoped(Fusion, State, Components)
local spectatorModes = scope:Value({})
local spectateIndex = scope:Value()
local isEnabled = scope:IsValid(spectateIndex)

scope:ScreenGui({
    Name = "UnitSpectate",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:UnitSpectate({
                OnNext = function()
                    Nodes.UNIT_SPECTATE_NEXT_MODE:FireSelf()
                end,
                OnPrevious = function()
                    Nodes.UNIT_SPECTATE_PREVIOUS_MODE:FireSelf()
                end,
                OnExit = function()
                    Nodes.UNIT_SPECTATE_EXIT:FireSelf()
                end,
                SelectedIndex = spectateIndex,
                SpectatorModes = spectatorModes
            })
        end
    end)
})
Nodes.HOOK_NODE_VALUE:InvokeSelf(Nodes.UNIT_SPECTATE_INDEX, spectateIndex)
Nodes.HOOK_NODE_VALUE:InvokeSelf(Nodes.UNIT_SPECTATE_MODES, spectatorModes)
