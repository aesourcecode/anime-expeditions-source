local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StageStar = require(Package.Components.Decals.StageStar),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    MapProcessor = require(Package.Components.Processors.Map),
    QuestDataProcessor = require(Package.Components.Processors.QuestData)
}

type Properties = PrimaryButton.Properties & {
    Text: Fusion.UsedAs<string>?,
    Icon: Fusion.UsedAs<string>?,
    Index: number?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    StarMissionKey: Fusion.UsedAs<string>?,
    Selected: Fusion.UsedAs<boolean>,
    Highlighted: Fusion.UsedAs<boolean>?,
    Locked: Fusion.UsedAs<boolean>
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(80, 80),
    TextSize = 28,
    Gradient = Colors.Gradients.BrightBlue
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local index = props.Index or 1
    local intro = scope:Intro(12, 1, (index - 1) * 0.05)

    return scope:PrimaryButton(Utils.merge(props, {
        Gradient = scope:Computed(function(use, scope: typeof(scope))
            if use(props.Locked) then
                return Colors.Gradients.DarkGrey
            end
            if use(props.Selected) or use(props.Highlighted) then
                return use(props.Gradient)
            end
            return Colors.Gradients.DarkGrey
        end),
        Selected = false,
        Outlined = props.Selected,
        BackgroundTransparency = scope:Lerp(1, 0, intro),
        TextTransparency = scope:Lerp(
            1,
            scope:Switch(props.Selected)({
                [true] = 0,
                [false] = 0.25
            }),
            intro
        ),

        Overlay = {
            props.Overlay,

            scope:Computed(function(use, scope: typeof(scope))
                if use(props.Locked) then
                    return
                end

                return scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Position = UDim2.fromScale(0.5, 1),
                    AnchorPoint = Vector2.new(0.5, 0.8),
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, -4),
                    ZIndex = 100,

                    [Children] = scope:ForPairs(
                        table.create(3, true),
                        function(use, scope: typeof(scope), index: number)
                            local questKey = scope:Output(string.format, "%s%i", props.StarMissionKey, index)
                            local questStates = scope:QuestDataProcessor({
                                Quest = questKey,
                                Category = "Star"
                            })

                            return index,
                                scope:Computed(function(use, scope: typeof(scope))
                                    if use(questStates.HasQuest) then
                                        return scope:StageStar({
                                            Size = UDim2.fromOffset(24, 24),
                                            Filled = questStates.Completed,
                                            LayoutOrder = index
                                        })
                                    end
                                end)
                        end
                    )
                })
            end),
            Locked = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.Locked) then
                    return
                end

                return scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 0.5,
                    BackgroundColor3 = Colors.Black,
                    ZIndex = 5,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = Constants.CornerRadius.PrimaryButton
                        },
                        scope:Icon_26px({
                            Position = UDim2.fromScale(0.5, 1),
                            AnchorPoint = Vector2.new(0.5, 0.8),
                            Icon = Images.Icons_26px.Locked,
                            ImageColor3 = Colors.LightGray,
                            ZIndex = 5
                        })
                    }
                }
            end)
        },

        [Children] = {
            props[Children],

            Selected = scope:Computed(function(use, scope: typeof(scope))
                if use(props.Selected) then
                    local intro = scope:Intro(12)

                    return scope:New "Frame" {
                        Size = scope:Lerp(UDim2.new(0, 4, 0.5, 0), UDim2.new(0, 4, 1, -16), intro),
                        Position = UDim2.new(1, 6, 0.5, 0),
                        AnchorPoint = Vector2.new(0, 0.5),
                        BackgroundTransparency = 1,
                        ClipsDescendants = true,

                        [Children] = scope:New "Frame" {
                            Size = UDim2.fromScale(2, 1),
                            BackgroundTransparency = scope:Lerp(1, 0.25, intro),

                            [Children] = scope:New "UICorner" {
                                CornerRadius = UDim.new(1, 0)
                            }
                        }
                    }
                end
            end)
        }
    }))
end
