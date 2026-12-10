local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local EventProcessor = require(Package.Components.Processors.Event)
local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    Sizeless = require(Package.Components.Base.Sizeless),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    AssetIcon = require(Package.Components.Icons.AssetIcon)
}

type Properties = Block.Properties & StyledTextLabel.Properties & {
    EventStates: EventProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    Padding = UDim.new(0, 12),

    TextSize = 20,
    TextTransparency = 0.25,
    TextXAlignment = Enum.TextXAlignment.Right,
    TextWrapped = true,
    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local eventStates = props.EventStates

    return scope:Block(Utils.merge(props, {
        BackgroundTransparency = 1,

        [Children] = {
            props[Children],

            scope:ForPairs(eventStates.DescriptionKeys, function(use, scope: typeof(scope), index: number)
                local info = scope:KeyOf(eventStates.Descriptions, index)
                local text = scope:KeyOf(info, "Text")
                local item = scope:KeyOf(info, "Item")
                local hasItem = scope:IsValid(item)
                local isOdd = index % 2 == 1

                return index,
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = props.HorizontalAlignment,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 6),
                        LayoutOrder = index,

                        [Children] = {
                            scope:SplitTextLabel(Utils.merge(props, {
                                Size = UDim2.new(),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                BackgroundTransparency = 1,
                                TextXAlignment = scope:Switch(props.HorizontalAlignment)({
                                    [Enum.HorizontalAlignment.Left] = Enum.TextXAlignment.Left,
                                    [Enum.HorizontalAlignment.Right] = Enum.TextXAlignment.Right,
                                    [Enum.HorizontalAlignment.Center] = Enum.TextXAlignment.Center
                                }),
                                Text = text,
                                Processors = TextProcessors.Quest,
                                LayoutOrder = if isOdd then 0 else 10,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })),
                            Item = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasItem) then
                                    return scope:Frame({
                                        Size = UDim2.fromOffset(56, 0),
                                        LayoutOrder = if isOdd then 10 else 0,

                                        [Children] = {
                                            scope:New "UIFlexItem" {
                                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                            },
                                            scope:Sizeless({
                                                [Children] = scope:AssetIcon({
                                                    Size = UDim2.fromOffset(56, 56),
                                                    Position = UDim2.fromScale(0.5, 0.5),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    Asset = item,
                                                    HasTooltip = true
                                                })
                                            })
                                        }
                                    })
                                end
                            end)
                        }
                    })
            end)
        }
    }))
end
