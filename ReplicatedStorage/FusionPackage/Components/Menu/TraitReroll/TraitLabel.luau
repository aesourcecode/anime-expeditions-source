local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local Out = Fusion.Out
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local TraitProcessor = require(Package.Components.Processors.Trait)
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    TraitIcon = require(Package.Components.Icons.Trait),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = StyledBlock.Properties & {
    TraitStates: TraitProcessor.State,
    RerollIntro: Fusion.Spring<number>?,
    ScaleSpring: Fusion.Spring<number>?,
    AbsoluteSize: Fusion.Value<Vector2>?,
    AbsolutePosition: Fusion.Value<Vector2>?,
    IsSubTrait: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(400, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    CornerRadius = UDim.new(0, 10)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local traitStates = props.TraitStates
    local traitHideTime = scope:GetState("TraitIconHidden")
    local isTraitHidden = scope:Computed(function(use)
        return not use(props.IsSubTrait) and use(traitHideTime) ~= nil
    end)

    -- Styling
    local _intro = scope:Intro(12)
    local rerollIntro = props.RerollIntro or scope:Intro(12)
    local scaleSpring = props.ScaleSpring or scope:Spring(scope:Value(0), 15, 0.5)
    local transparency = scope:Lerp(1, 0, rerollIntro)
    local shineParent = scope:Value()

    local function changeEffect()
        scaleSpring:addVelocity(10)
        rerollIntro:setPosition(0)
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.8,
            Gradient = traitStates.Gradient,
            Lifetime = 0.5,
            Rotation = 180,
            CornerRadius = props.CornerRadius,
            Parent = shineParent
        })
    end

    table.insert(
        scope,
        scope:Observer(traitStates.Trait):onChange(function()
            Utils.debounceCall(0.25, false, changeEffect)
        end)
    )

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 10),
                PaddingBottom = UDim.new(0, 10),
                PaddingRight = UDim.new(0, 10),
                PaddingLeft = scope:Switch(traitStates.HasTrait)({
                    [false] = UDim.new(0, 24),
                    [true] = UDim.new(0, 16)
                })
            },
            scope:New "Frame" {
                Size = UDim2.fromOffset(64, 64),
                BackgroundTransparency = 1,
                Visible = traitStates.HasTrait,

                [Children] = {
                    scope:TraitIcon({
                        Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.fromScale(1.5, 1.5), scaleSpring),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Trait = traitStates.Trait,
                        ImageTransparency = transparency,
                        Visible = scope:Not(isTraitHidden),
                        Animated = true,

                        [Out("AbsoluteSize")] = props.AbsoluteSize,
                        [Out("AbsolutePosition")] = props.AbsolutePosition
                    })
                }
            },
            scope:Block({
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                Padding = UDim.new(0, 0),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingBottom = UDim.new(0, 6)
                    },
                    Name = scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use)
                            local isTraitHidden = use(isTraitHidden)
                            if isTraitHidden then
                                local traitRarity = use(traitStates.Rarity)
                                return `{traitRarity} Trait`
                            end
                            local displayName = use(traitStates.Name)
                            if not displayName then
                                local isSubTrait = use(props.IsSubTrait)
                                displayName = if isSubTrait then "No Sub Trait" else "No Trait"
                            end
                            return displayName
                        end),
                        TextSize = 32,
                        TextTransparency = transparency,
                        StrokeTransparency = transparency,
                        TextGradient = scope:ScrollingGradient({
                            ColorSequence = traitStates.Gradient,
                            Keypoints = 3
                        })
                    }),
                    Chance = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Switch(isTraitHidden)({
                            [false] = scope:Switch(traitStates.HasTrait)({
                                [true] = scope:Computed(function(use, scope: typeof(scope))
                                    local chance = use(traitStates.Chance) or 0
                                    return `{Utils.roundNumber(chance * 100, 2)}% Roll Chance`
                                end),
                                [false] = "Reroll to gain a random trait!"
                            }),
                            [true] = "Revealing..."
                        }),
                        TextSize = 20,
                        TextTransparency = scope:Lerp(1, 0.25, rerollIntro),
                        StrokeTransparency = transparency,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                    })
                }
            })
        },
        Styling = {
            props.Styling,

            shineParent:set(scope:New "Frame" {
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 24, 1, -12), scaleSpring),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Colors.Black,
                ZIndex = -10,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:Stroke({
                        Thickness = 2,
                        Color = Colors.White,
                        Transparency = 0.6,
                        CornerRadius = props.CornerRadius,

                        [Children] = scope:New "UIGradient" {
                            Color = scope:ScrollingGradient({
                                ColorSequence = traitStates.Gradient,
                                Keypoints = 3
                            })
                        }
                    }),
                    scope:Stroke({
                        Thickness = 3,
                        Inset = -2,
                        Color = Colors.White,
                        Transparency = 0.8,
                        CornerRadius = props.CornerRadius,

                        [Children] = scope:New "UIGradient" {
                            Color = scope:ScrollingGradient({
                                ColorSequence = traitStates.Gradient,
                                Keypoints = 3
                            })
                        }
                    })
                }
            })
        },

        [Children] = {
            props[Children]
        }
    }))
end
