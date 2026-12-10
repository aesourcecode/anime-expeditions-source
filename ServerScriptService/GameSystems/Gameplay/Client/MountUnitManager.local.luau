local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Fusion = require("@packages/Fusion")
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    UnitManager = require(FusionPackage.Components.Menu.UnitManager)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:GetState("UnitManagerEnabled")
local hasOpened = scope:Value(false)
local activeDialogue = scope:GetState("ActiveDialogue", {})
Nodes.REGISTER_MENU:InvokeSelf("UnitManager", isEnabled)

-- Building the manager (grid of unit cards) is expensive; build it once on the first open
-- of a game session, then only toggle visibility. It is torn down when leaving the game
-- (see the IsInGame observer below).
scope:Observer(isEnabled):onBind(function()
    if peek(isEnabled) and not peek(hasOpened) then
        hasOpened:set(true)
    end
end)

scope:ScreenGui({
    Name = "UnitManager",
    ClipToDeviceSafeArea = false,
    ScreenInsets = Enum.ScreenInsets.None,
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(hasOpened) and use(Shared.IsInGame) then
            return scope:UnitManager({
                Visible = isEnabled
            })
        end
    end)
})

scope:BindAction("UnitManagerUpgrade", function(gameUnitId: string, upgrade: number?)
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if replica then
        replica:FireServer("UpgradeGameUnit", gameUnitId, upgrade)
    end
end)
scope:BindAction("UnitManagerChangeTargetType", function(gameUnitId: string, priority: string?)
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if replica then
        replica:FireServer("ChangeGameUnitPriority", gameUnitId, priority)
    end
end)
scope:BindAction("UnitManagerToggleAutoUpgrade", function(gameUnitId: string, priority: number?)
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if replica then
        replica:FireServer("ChangeGameUnitAutoUpgradePriority", gameUnitId, priority)
    end
end)
scope:BindAction("UnitManagerDisableAutoUpgrade", function(gameUnitId: string)
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if replica then
        replica:FireServer("DisableGameUnitAutoUpgrade", gameUnitId)
    end
end)
scope:BindAction("UnitManagerSell", function(gameUnitId: string)
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if replica then
        replica:FireServer("SellGameUnit", gameUnitId)
    end
end)
scope:BindAction("UnitManagerSellAll", function()
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if replica then
        replica:FireServer("SellAllGameUnits")
    end
end)
scope:BindAction("UnitManagerSelectUnit", function(gameUnitId: string)
    local unitModel = Nodes.GET_UNIT_MODEL_FROM_ID:InvokeSelf(gameUnitId)
    if unitModel then
        Nodes.SELECT_INSTANCE:FireSelf(unitModel)
    end
end)
scope:BindAction("UnitManagerToggleVFX", function(gameUnitId: string)
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if replica then
        replica:FireServer("ToggleUnitVFX", gameUnitId)
    end
end)
scope:BindAction("UnitManager_PauseAutoUpgrade", function(...)
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if replica then
        replica:FireServer("SetUnitAutoUpgradePaused", ...)
    end
end)
scope:BindAction("UnitManager_PausePhantomPlacement", function(...)
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if replica then
        replica:FireServer("SetUnitPhantomPlacementPaused", ...)
    end
end)
scope:BindAction("UnitManager_ActivateAbility", function(gameUnitId: string, abilityName: string)
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if replica then
        replica:FireServer("ActivateUnitAbility", gameUnitId, abilityName)
    end
end)
scope:BindAction("UnitManager_ToggleAutoAbility", function(gameUnitId: string, abilityName: string)
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if replica then
        replica:FireServer("ToggleAutoAbility", gameUnitId, abilityName)
    end
end)

scope:BindAction("UnitManagerToggleLock", function(gameUnitId: string, abilityName: string)
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if replica then
        replica:FireServer("ToggleUnitLock", gameUnitId)
    end
end)

scope:BindInputBegan("ToggleUnitManager", function()
    if peek(Shared.IsInGame) and not next(peek(activeDialogue)) then
        Actions.ToggleMenu("UnitManager")
    end
end)
scope:Observer(Shared.IsInGame):onChange(function()
    if not peek(Shared.IsInGame) then
        isEnabled:set(false)
        hasOpened:set(false)
    end
end)
