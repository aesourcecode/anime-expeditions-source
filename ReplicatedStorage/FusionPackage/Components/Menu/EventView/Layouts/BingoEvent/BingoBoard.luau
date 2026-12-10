local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Burst = require(Package.Components.Effects.Burst),
    EventProcessor = require(Package.Components.Processors.Event),
    BingoTile = require(Package.Components.Menu.EventView.Layouts.BingoEvent.BingoTile),
    BingoReward = require(Package.Components.Menu.EventView.Layouts.BingoEvent.BingoReward)
}

type Properties = ThemedBlock.Properties & {
    EventStates: EventProcessor.State
}

local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Vertical,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    VerticalFlex = Enum.UIFlexAlignment.Fill,
    Padding = UDim.new(0, 16),

    Theme = "Ink"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local eventStates = props.EventStates
    local filledSpots = scope:TKeyOf(eventStates.PlayerData, { "FilledSpots" }, {})
    local lineRewards = scope:TKeyOf(eventStates.Info, { "BingoLineRewards" }, {})
    local tileReward = scope:TKeyOf(eventStates.Info, { "BingoSpotRewards", 1 })

    -- Styling
    local component = scope:Value()
    local scale = scope:Spring(scope:Value(1), 12)
    local gradient = props.Gradient

    scope:Observer(props.Claimed):onChange(function()
        scale:setVelocity(15)
        scope:Burst({
            Size = UDim2.fromScale(4, 4),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Gradient = props.Gradient,
            Count = 16,
            Parent = component,
            ZIndex = 100
        })
    end)

    -- Functions

    return scope:ThemedBlock(Utils.merge(props, {
        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 24),
                PaddingBottom = UDim.new(0, 24),
                PaddingLeft = UDim.new(0, 24),
                PaddingRight = UDim.new(0, 24)
            },

            scope:ForPairs(table.create(5, true), function(use, scope: typeof(scope), row: number)
                local isClaimed = scope:TKeyOf(eventStates.PlayerData, { "ClaimedRows", tostring(row) })

                return row,
                    scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        VerticalFlex = Enum.UIFlexAlignment.Fill,
                        Padding = UDim.new(0, 16),
                        LayoutOrder = row,

                        [Children] = {
                            scope:ForPairs(table.create(5, true), function(use, scope: typeof(scope), column: number)
                                local tileIndex = (row - 1) * 5 + column

                                return column,
                                    scope:BingoTile({
                                        Index = tileIndex,
                                        Reward = tileReward,
                                        Stamped = scope:KeyOf(filledSpots, tostring(tileIndex)),
                                        Theme = "Arcade",
                                        Gradient = gradient,
                                        LayoutOrder = tileIndex
                                    })
                            end),
                            RowReward = scope:BingoReward({
                                RewardEntry = scope:TKeyOf(lineRewards, { 1 }),
                                Claimed = isClaimed,
                                Theme = "Arcade",
                                Gradient = gradient,
                                LayoutOrder = row * 10 + 9
                            })
                        }
                    })
            end),

            ColumnRewards = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                VerticalFlex = Enum.UIFlexAlignment.Fill,
                Padding = UDim.new(0, 16),
                LayoutOrder = 100,

                [Children] = {
                    scope:ForPairs(table.create(5, true), function(use, scope: typeof(scope), column: number)
                        local isClaimed = scope:TKeyOf(eventStates.PlayerData, { "ClaimedColumns", tostring(column) })

                        return column,
                            scope:BingoReward({
                                RewardEntry = scope:TKeyOf(lineRewards, { 1 }),
                                Claimed = isClaimed,
                                Theme = "Arcade",
                                Gradient = gradient,
                                LayoutOrder = column
                            })
                    end),
                    scope:Frame({
                        Size = UDim2.fromScale(1, 1),
                        LayoutOrder = 100000,

                        [Children] = scope:New "UIAspectRatioConstraint" {}
                    })
                }
            })
        },

        [Children] = {
            props[Children],

            scope:New "UIAspectRatioConstraint" {}
        }
    }))
end
