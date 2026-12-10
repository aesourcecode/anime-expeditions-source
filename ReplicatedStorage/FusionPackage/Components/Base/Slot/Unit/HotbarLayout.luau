local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    DarkTag = require(Package.Components.Labels.DarkTag),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)
}

type Properties = {
    UnitStates: UnitProcessor.State,
    Selected: Fusion.UsedAs<boolean>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local unitStates = props.UnitStates
    local unitStatStates = scope:UnitStatsProcessor(unitStates)
    local placementCount = scope:KeyOf(Dependencies.GamePlayerState, "PlacementCounts", unitStates.Asset)
    local displayedPlacementCount = scope:Computed(function(use, scope: typeof(scope))
        local gamemode = use(scope:KeyOf(Dependencies.GameState, "Parameters", "Gamemode"))
        local isHelper = use(scope:KeyOf(unitStates.UnitData, "IsHelper"))
        if gamemode ~= "Expedition" or not isHelper then
            return use(placementCount) or 0
        end

        local asset = use(unitStates.Asset)
        if not asset then
            return 0
        end
        local count = 0
        for _, gameUnitData in use(Dependencies.GameUnits) or {} do
            local data = use(gameUnitData) or {}
            if use(data.Owner) ~= Players.LocalPlayer then
                continue
            end
            if use(data.IsClone) or use(data.IsSubUnit) then
                continue
            end
            local unitData = use(data.UnitData) or {}
            if use(unitData.Asset) == asset then
                count += 1
            end
        end
        return count
    end)

    scope:Observer(unitStatStates.HasSufficientYen):onChange(function(use)
        if peek(unitStatStates.HasSufficientYen) then
            props.UIScale:addVelocity(10)
        end
    end)

    return {
        Name = "",
        ViewportColor = scope:Computed(function(use, scope: typeof(scope))
            if not use(unitStatStates.HasSufficientYen) then
                return Colors.Gray
            end
            return Colors.White
        end),

        Inner = {
            Cost = scope:Computed(function(use, scope: typeof(scope))
                if use(unitStates.HasUnit) and not use(props.Selected) then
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
                                    local cost = use(unitStatStates.Cost)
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
                                    if use(unitStatStates.HasSufficientYen) then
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
                if use(unitStates.HasUnit) and not use(unitStatStates.HasSufficientYen) then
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
            end),
            Placing = scope:Computed(function(use, scope: typeof(scope))
                if use(unitStates.HasUnit) and use(props.Selected) then
                    local canPlace = scope:Computed(function(use, scope: typeof(scope))
                        local placementCount = use(placementCount) or 0
                        local placementLimit = use(unitStates.PlacementLimit) or math.huge

                        return placementCount < placementLimit
                    end)
                    local placementGradient = scope:Computed(function(use, scope: typeof(scope))
                        if use(canPlace) then
                            return Colors.Gradients.SolidWhite
                        end
                        return Colors.Gradients.BrightRed
                    end)
                    local placementColor = scope:Computed(function(use, scope: typeof(scope))
                        if use(canPlace) then
                            return Colors.IndicatorBlue
                        end
                        return Colors.Red
                    end)

                    return {
                        scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundColor3 = placementColor,
                            BackgroundTransparency = 0.25,
                            ZIndex = 10,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = Constants.CornerRadius.Slot
                                },
                                scope:GradientShine({
                                    Color = placementGradient,
                                    Speed = 0.5,
                                    Interval = 1,
                                    Rotation = -90
                                })
                            }
                        },
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0.18),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                local placementCount = use(displayedPlacementCount)
                                local placementLimit = use(unitStates.PlacementLimit)
                                local limitText = if math.isinf(placementLimit) then "∞" else placementLimit
                                return `{placementCount}/{limitText}`
                            end),
                            TextGradient = placementGradient,
                            TextScaled = true,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            RichText = false,
                            ZIndex = 10
                        }),
                        scope:Stroke({
                            Thickness = 5,
                            Inset = 5,
                            Color = placementColor,
                            CornerRadius = Constants.CornerRadius.Slot,
                            ZIndex = 10,

                            [Children] = {
                                scope:GradientShine({
                                    Color = placementGradient,
                                    Speed = 0.5,
                                    Interval = 1,
                                    Rotation = -90
                                })
                            }
                        }),
                        scope:Stroke({
                            Thickness = 2,
                            Color = Colors.White,
                            Transparency = 0.25,
                            CornerRadius = Constants.CornerRadius.Slot,
                            ZIndex = 9
                        })
                    }
                end
            end)
        }
    }
end
