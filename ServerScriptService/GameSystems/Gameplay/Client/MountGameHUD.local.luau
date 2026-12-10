local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    TopHUD = require(FusionPackage.Components.HUD.Game.TopHUD),
    RightHUD = require(FusionPackage.Components.HUD.Game.RightHUD),
    PlacementControls = require(FusionPackage.Components.Game.PlacementControls)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(true)
local isUnitManagerEnabled = scope:GetState("UnitManagerEnabled")
local gamemodeDirectory = scope:ChildOf(FusionPackage.Components.Gamemodes, Shared.GameStates.Gamemode)
local gamemodeComponent = scope:ChildOf(gamemodeDirectory, "MountGamemode")

scope:ScreenGui({
    Name = "TopGameHUD",

    [Children] = {
        TopHUD = scope:Computed(function(use, scope: typeof(scope))
            if use(isEnabled) and use(Shared.IsInGame) then
                return scope:TopHUD({})
            end
        end),
        InputBinding = scope:Computed(function(use, scope: typeof(scope))
            if use(Shared.IsInGame) then
                scope:BindInputBegan("ToggleAutoSkipWaves", function()
                    Nodes.CLIENT_TOGGLE_AUTO_SKIP_WAVES:FireServer()
                end)
                scope:BindInputBegan("ToggleAutoUpgradeOnPlacement", function()
                    Nodes.CLIENT_TOGGLE_AUTO_UPGRADE_ON_PLACEMENT:FireServer()
                end)
            end
        end),
        MountGamemode = scope:Computed(function(use, scope: typeof(scope))
            if use(isEnabled) and use(Shared.IsInGame) then
                return scope:Construct(gamemodeComponent, {})
            end
        end)
    }
})
scope:ScreenGui({
    Name = "RightGameHUD",

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) and use(Shared.IsInGame) and not use(isUnitManagerEnabled) then
            return scope:RightHUD({})
        end
    end)
})
scope:PlacementControls()

scope:BindAction("ToggleGameHUD", function()
    isEnabled:set(not peek(isEnabled))
end)

scope:Observer(Shared.IsInGame):onChange(function()
    if not peek(Shared.IsInGame) then
        Nodes.SELECTED_HOTBAR_INDEX:Set(nil)
    end
end)

Nodes.TOGGLE_GAME_HUD:Connect(function(newValue: boolean?)
    if type(newValue) == "boolean" then
        isEnabled:set(newValue)
    else
        isEnabled:set(not peek(isEnabled))
    end
end)
