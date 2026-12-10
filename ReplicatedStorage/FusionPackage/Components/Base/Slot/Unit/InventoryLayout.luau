local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    DarkTag = require(Package.Components.Labels.DarkTag),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitStatProcessor = require(Package.Components.Processors.Asset.UnitStat)
}

type Properties = {
    UnitStates: UnitProcessor.State,
    Selected: Fusion.UsedAs<boolean>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local unitStates = props.UnitStates

    -- debug.profilebegin("UnitSlotInvLayout")
    local isEquipped = scope:Fallback(props.Equipped, unitStates.Equipped)
    local placementCost = scope:UnitStatProcessor(Utils.merge(unitStates, {
        Stat = "Cost"
    }))

    local component = {
        Outer = {},
        Text = {
            Cost = scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local placementCost = use(placementCost)
                    if type(placementCost) == "number" then
                        if placementCost > 999999 then
                            return `{Constants.Yen}{Utils.convertNumber(placementCost)}`
                        end
                        return `{Constants.Yen}{Utils.formatNumber(placementCost)}`
                    end
                    return placementCost or ""
                end),
                TextGradient = Colors.Gradients.Yen,
                TextSize = 18,
                TextXAlignment = Enum.TextXAlignment.Right,
                RichText = false
            })
        },
        Inner = {},
        Content = {
            Equipped = scope:Computed(function(use, scope: typeof(scope))
                if use(isEquipped) then
                    return scope:Icon_26px({
                        Position = UDim2.fromScale(0.95, 0.05),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Icon = Images.Icons_26px.Check,
                        ImageGradient = Colors.Gradients.Green,
                        ZIndex = 7
                    })
                end
            end),
            Training = scope:Computed(function(use, scope: typeof(scope))
                if use(unitStates.Training) then
                    return scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundColor3 = Color3.new(),
                        BackgroundTransparency = 0.5,
                        ZIndex = 900,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = Constants.CornerRadius.Slot
                            },
                            scope:New "UIListLayout" {
                                FillDirection = Enum.FillDirection.Vertical,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                SortOrder = Enum.SortOrder.LayoutOrder
                            },
                            scope:Icon_26px({
                                Size = UDim2.fromOffset(32, 32),
                                Icon = Images.Icons_26px.Sword
                            }),
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Training...",
                                TextSize = 20,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                LayoutOrder = 10
                            })
                        }
                    }
                end
            end)
        }
    }
    -- debug.profileend()
    return component
end
