local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Package = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(Package.Components.Base.ScreenGui),
    FriendMarkers = require(Package.Components.HUD.FriendMarkers),
    PlayerTargets = require(Package.Components.HUD.FriendMarkers.PlayerTargets),
    SettingProcessor = require(Package.Components.Processors.Setting)
}

local scope = scoped(Fusion, State, Components)

-- States
local targets = scope:PlayerTargets()
local hudEnabled = scope:Value(true)
local friendMarkersEnabled = scope:KeyOf(scope:SettingProcessor("FriendMarkersEnabled"), "Value")

-- Mounting
local screenGui = scope:ScreenGui({
    Name = "FriendMarkers",
    ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
    SafeAreaCompatibility = Enum.SafeAreaCompatibility.None,
    DisplayOrder = -10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if
            not use(hudEnabled)
            or not use(friendMarkersEnabled)
            or use(Shared.IsInGame)
            or use(Shared.IsInAFKChamber)
            or use(Shared.IsMenuOpen)
            or use(Shared.IsCutsceneActive)
            or use(Shared.IsFreeCamEnabled)
        then
            return nil
        end

        return scope:FriendMarkers({
            Targets = targets
        })
    end)
})
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.ResetOnSpawn = false

-- Functions
table.insert(
    scope,
    Nodes.TOGGLE_PLAYER_OVERHEAD:Connect(function(enabled: boolean?)
        hudEnabled:set(if enabled == nil then not peek(hudEnabled) else enabled)
    end)
)

script.Destroying:Connect(function()
    scope:doCleanup()
end)
