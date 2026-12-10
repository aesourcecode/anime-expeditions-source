local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    UnitView = require(FusionPackage.Components.Game.GameUnitView)
}

local scope = scoped(Fusion, State, Components)
local selectedHotbarIndex = scope:GetState("SelectedHotbarIndex")
local isPlacingUnit = scope:IsValid(selectedHotbarIndex)
local allowedMenus = { "UnitManager", "StageInfo" }

-- Functions
local function sendRequest(requestName: string, ...)
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if not replica then
        return
    end

    local unitModel = peek(Dependencies.SelectedInstance)
    local gameUnitId = Nodes.GET_ID_FROM_UNIT_MODEL:InvokeSelf(unitModel)

    replica:FireServer(requestName, gameUnitId, ...)
end

local function spectateUnit()
    local replica = Nodes.GET_GAME_PLAYER_REPLICA:InvokeSelf()
    if replica then
        local unitModel: Model = peek(Dependencies.SelectedInstance)
        Nodes.SPECTATE_UNIT:InvokeSelf(unitModel)
    end
end

local function upgradeGameUnit(upgrade: number?)
    sendRequest("UpgradeGameUnit", tonumber(upgrade))
end

local function sellGameUnit()
    sendRequest("SellGameUnit")
end

local function changeGameUnitPriority(priority: string?)
    sendRequest("ChangeGameUnitPriority", priority)
end

-- Mount
scope:ScreenGui({
    Name = "UnitView",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if not use(Shared.IsInGame) then
            return
        end

        return scope:UnitView({
            Position = scope:Switch(Shared.IsGameUnitSelected)({
                Default = UDim2.fromScale(-1, 0.5),
                [true] = UDim2.fromScale(0, 0.5)
            }),
            UnitStates = Shared.SelectedGameUnitStates,
            Visible = Shared.IsGameUnitSelected,

            OnClose = function()
                Nodes.SELECTED_INSTANCE:Set(nil)
            end,

            [Children] = scope:Computed(function(use, scope: typeof(scope))
                if use(Shared.IsGameUnitSelected) then
                    local activeMenu = Nodes.GET_ACTIVE_MENU:InvokeSelf()
                    if activeMenu and not table.find(allowedMenus, activeMenu) then
                        Nodes.CLOSE_ALL_MENUS:FireSelf()
                    end

                    table.insert(
                        scope,
                        Nodes.BIND_INPUT_BEGAN:InvokeSelf("UpgradeGameUnit", function(...)
                            if peek(isPlacingUnit) then
                                return
                            end
                            upgradeGameUnit(...)
                        end)
                    )
                    table.insert(
                        scope,
                        Nodes.BIND_INPUT_BEGAN:InvokeSelf("SellGameUnit", function(...)
                            if peek(isPlacingUnit) then
                                return
                            end
                            sellGameUnit(...)
                        end)
                    )
                    table.insert(
                        scope,
                        Nodes.BIND_INPUT_BEGAN:InvokeSelf("ChangeGameUnitPriority", function(...)
                            if peek(isPlacingUnit) then
                                return
                            end
                            changeGameUnitPriority(...)
                        end)
                    )
                end
            end)
        })
    end)
})

-- Connections
scope:BindAction("ChangeGameUnitPriority", changeGameUnitPriority)
scope:BindAction("UpgradeGameUnit", upgradeGameUnit)
scope:BindAction("SellGameUnit", sellGameUnit)
scope:BindAction("SpectateUnit", spectateUnit)

scope:BindInputBegan("AutoUpgradeGameUnit", function()
    sendRequest("ChangeGameUnitAutoUpgradePriority")
end)

scope:BindAction("ActivateUnitAbility", function(abilityName: string)
    sendRequest("ActivateUnitAbility", abilityName)
end)
scope:BindAction("ToggleAutoAbility", function(abilityName: string)
    sendRequest("ToggleAutoAbility", abilityName)
end)
scope:BindAction("SetUnitMode", function(modeName: string, optionName: string)
    sendRequest("SetUnitMode", modeName, optionName)
end)
scope:BindAction("UnitView_EnableVFX", function()
    sendRequest("ToggleUnitVFX")
end)
scope:BindAction("UnitView_DisableVFX", function()
    sendRequest("ToggleUnitVFX")
end)

-- Close Unit View if unallowed menu is opened
Nodes.TOGGLE_MENU:Connect(function(menuName: string, isEnabled: boolean)
    if not table.find(allowedMenus, menuName) then
        Nodes.SELECTED_INSTANCE:Set(nil)
    end
end)
Nodes.CLOSE_ALL_MENUS:Connect(function()
    Nodes.SELECTED_INSTANCE:Set(nil)
end)
