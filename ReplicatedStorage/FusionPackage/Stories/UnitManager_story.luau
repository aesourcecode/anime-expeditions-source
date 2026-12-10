local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local ImportBatcher = require(Package.Utils.ImportBatcher)

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    UnitManager = require(Package.Components.Menu.UnitManager),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            local importBatcher = ImportBatcher.new({
                Interval = 1 / 10,
                MaxStateDepth = 1,

                Set = Dependencies.SetGameUnits,
                SetPath = Dependencies.SetGameUnitsPath
            })
            table.insert(scope, importBatcher)

            local character = Actions.GetAssetModel("Sabo")
            local isVisible = scope:Value(true)

            local gameUnitData = {
                UnitID = "1",
                UnitData = peek(Dependencies.PlayerData).UnitData["1"],
                Owner = Players.LocalPlayer,
                Upgrade = 1,

                SellValue = 50,

                Abilities = { SaboAbility1 = {}, SparkleAbility1 = {} },
                TargetPriority = "First",
                IsPhantom = true,
                ID = "1"
            }
            local dataState = {}

            for index = 1, 10 do
                local model = character:Clone()
                model.Name = tostring(index)
                dataState[model] = Utils.merge(gameUnitData, { ID = tostring(index) })
                importBatcher:SetKey(model, dataState)
                table.insert(scope, model)
            end

            Dependencies.GamePlayerState.AutoUpgradePriorities = {}
            Dependencies.GamePlayerState = scope:Value(Dependencies.GamePlayerState)

            scope:New "Frame" {
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.X,
                Position = UDim2.new(0, 16, 0.5, 0),
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundTransparency = 1,
                Parent = target,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:DeviceScale()
                    },
                    scope:New "UIListLayout" {
                        Padding = UDim.new(0, 4),
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        SortOrder = Enum.SortOrder.LayoutOrder
                    },
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(160, 48),
                        Text = "Test",

                        [OnEvent("Activated")] = function()
                            isVisible:set(not peek(isVisible))
                        end
                    })
                }
            }
            scope:New "ScreenGui" {
                ClipToDeviceSafeArea = false,
                ScreenInsets = Enum.ScreenInsets.None,
                Parent = target,

                [Children] = scope:Computed(function(use, scope: typeof(scope))
                    if use(isVisible) then
                        return scope:UnitManager({})
                    end
                end)
            }

            scope:TooltipController({})

            scope:BindAction("GetAllowedUnitTargeting", function()
                return {
                    "First",
                    "Last",
                    "Closest",
                    "Strongest",
                    "Weakest",
                    "None"
                }
            end)
            scope:BindAction("UnitManagerUpgrade", function(gameUnitId: string, upgrade: number?)
                for model in Dependencies.GameUnits do
                    if model.Name == gameUnitId then
                        dataState[model].Upgrade = upgrade or dataState[model].Upgrade + 1
                        Dependencies.GameUnits:set(dataState)
                    end
                end
            end)
            scope:BindAction("UnitManagerToggleAutoUpgrade", function(gameUnitId: string, priority: number?)
                local playerState = peek(Dependencies.GamePlayerState)

                if priority then
                    playerState.AutoUpgradePriorities[gameUnitId] = priority
                else
                    local currentPriority = playerState.AutoUpgradePriorities[gameUnitId]
                    if currentPriority then
                        playerState.AutoUpgradePriorities[gameUnitId] += 1
                    else
                        playerState.AutoUpgradePriorities[gameUnitId] = 1
                    end
                end
                Dependencies.GamePlayerState:set(playerState)
            end)
            scope:BindAction("UnitManagerDisableAutoUpgrade", function(gameUnitId: string)
                local playerState = peek(Dependencies.GamePlayerState)
                playerState.AutoUpgradePriorities[gameUnitId] = nil
                Dependencies.GamePlayerState:set(playerState)
            end)

            table.insert(
                scope,
                task.spawn(function()
                    while true do
                        local _now = os.clock()
                        local _, data = next(dataState)

                        -- data.SellValue += 1

                        for _, data in dataState do
                            data.SellValue += 1
                            -- data.GameValues.SellValue += 1
                        end
                        Dependencies.GameUnits:set(dataState)
                        -- warn(os.clock() - now)
                        task.wait(0.1)
                    end
                end)
            )
        end)
    )

    return function()
        task.spawn(function()
            scope:doCleanup()
            print("yay")
        end)
    end
end
