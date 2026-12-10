local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Slot = require(Package.Components.Base.Slot)
local VillainEnemyProcessor = require(Package.Components.Gamemodes.VillainInvasion.EnemyProcessor)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    SlotTooltip = require(Package.Components.Gamemodes.VillainInvasion.SlotTooltip),
    VillainEnemyProcessor = require(Package.Components.Gamemodes.VillainInvasion.EnemyProcessor)
}

type Properties = Slot.Properties & {
    EnemyStates: VillainEnemyProcessor.State
}
local DefaultProperties: Properties = {
    Name = "",
    AssetType = "Enemy"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local enemyStates: VillainEnemyProcessor.State = props.EnemyStates

    local playerYen = scope:KeyOf(Dependencies.GamePlayerState, "Yen")
    local hasInsufficientYen = scope:IsLessThan(playerYen, enemyStates.PlacementCost)
    local hasSufficientYen = scope:Not(hasInsufficientYen)

    return scope:Slot(Utils.merge(props, {
        [Keys.Tooltip] = scope:Switch(enemyStates.HasEnemy)({
            [true] = function(scope: Fusion.Scope)
                local scope = innerScope(scope, Fusion, State, Components)

                return scope:SlotTooltip({
                    EnemyStates = enemyStates,
                    Inputs = props.Inputs
                })
            end
        }),

        InnerContent = {
            Cost = scope:Computed(function(use, scope: typeof(scope))
                if use(enemyStates.HasEnemy) and not use(props.Selected) then
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0.2),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Position = UDim2.new(0.5, 0, 1, -4),
                        AnchorPoint = Vector2.new(0.5, 1),
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 0),
                        ZIndex = 10,

                        [Children] = {
                            Cost = scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    local cost = use(enemyStates.PlacementCost)
                                    if type(cost) == "number" then
                                        if cost > 999999 then
                                            return `{Constants.Yen}{Utils.convertNumber(cost)}`
                                        elseif cost > 0 then
                                            return `{Constants.Yen}{Utils.formatNumber(cost)}`
                                        end
                                        return ""
                                    end
                                    return cost or ""
                                end),
                                TextGradient = scope:Computed(function(use, scope: typeof(scope))
                                    if use(hasSufficientYen) then
                                        return Colors.Gradients.Yen
                                    end
                                    return Colors.Gradients.InsufficientCash
                                end),
                                TextSize = 22,
                                TextXAlignment = Enum.TextXAlignment.Center,
                                RichText = false
                            })
                        }
                    })
                end
            end)
        },
        Content = {
            InsufficientYen = scope:Computed(function(use, scope: typeof(scope))
                if use(enemyStates.HasEnemy) and not use(hasSufficientYen) then
                    return scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundColor3 = Color3.new(),
                        BackgroundTransparency = 0.5,
                        ZIndex = 100,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = Constants.CornerRadius.Slot
                            }
                        }
                    }
                end
            end)
        }
    }))
end
