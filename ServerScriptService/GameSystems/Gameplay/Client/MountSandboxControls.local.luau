local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    SandboxControls = require(FusionPackage.Components.Game.SandboxControls)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
local currentGamemode = scope:KeyOf(Dependencies.GameState, "Parameters", "Gamemode")
Nodes.REGISTER_MENU:InvokeSelf("SandboxControls", isEnabled)

scope:ScreenGui({
    Name = "SandboxControls",
    ClipToDeviceSafeArea = false,
    ScreenInsets = Enum.ScreenInsets.None,
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if not use(isEnabled) then
            return
        end

        local currentGamemode = use(currentGamemode)
        if currentGamemode ~= "Sandbox" and currentGamemode ~= "Lobby" then
            return
        end

        return scope:SandboxControls({})
    end)
})

-- Actions
scope:BindAction("Sandbox_PlaceUnit", function(...)
    Nodes.SEND_GAME_REQUEST:FireSelf(nil, "PlaceUnit", ...)
    Nodes.TOGGLE_MENU:FireSelf("SandboxControls", false)
end)

scope:BindAction("Sandbox_SetElementalMultiplier", function(...)
    Nodes.SEND_GAME_REQUEST:FireSelf(nil, "SetElementalMultiplier", ...)
end)

scope:BindAction("Sandbox_ClearUnits", function(...)
    Nodes.SEND_GAME_REQUEST:FireSelf(nil, "ClearUnits", ...)
end)
scope:BindAction("Sandbox_SpawnEnemy", function(...)
    Nodes.SEND_GAME_REQUEST:FireSelf(nil, "SpawnEnemy", ...)
end)
scope:BindAction("Sandbox_ClearEnemies", function(...)
    Nodes.SEND_GAME_REQUEST:FireSelf(nil, "ClearEnemies", ...)
end)
scope:BindAction("Sandbox_SetUnitStats", function(...)
    Nodes.SEND_GAME_REQUEST:FireSelf(nil, "SetUnitStats", ...)
end)
scope:BindAction("Sandbox_SelectMap", function(...)
    Nodes.SEND_GAME_REQUEST:FireSelf(nil, "SelectMap", ...)
    isEnabled:set(false)
end)
scope:BindAction("Sandbox_SkipWave", function(...)
    Nodes.SEND_GAME_REQUEST:FireSelf(nil, "SkipWave", ...)
end)
scope:BindAction("Sandbox_ToggleModifier", function(...)
    Nodes.SEND_GAME_REQUEST:FireSelf(nil, "ToggleModifier", ...)
end)
scope:BindAction("Sandbox_ClearModifiers", function(...)
    Nodes.SEND_GAME_REQUEST:FireSelf(nil, "ClearModifiers", ...)
end)
scope:BindAction("Sandbox_SetEnemySpawnPosition", function(...)
    Nodes.SEND_GAME_REQUEST:FireSelf(nil, "SetEnemySpawnPosition", ...)
    Nodes.TOGGLE_MENU:FireSelf("SandboxControls", false)
end)

-- Game Parameters
scope:BindAction("Sandbox_SetGameParameter", function(parameter: string, ...)
    Nodes.SEND_GAME_REQUEST:FireSelf(nil, `Set{parameter}`, ...)
end)

scope:Observer(currentGamemode):onChange(function()
    isEnabled:set(false)
end)
