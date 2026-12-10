local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local TutorialHUD = require(ReplicatedStorage.Shared.Information.TutorialHUD)

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Billboards = require(Package.Components.Base.Billboards),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Wind = require(Package.Components.Decals.Wind),
    Wheel = require(Package.Components.Decals.Wheel),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TutorialStep = require(Package.Components.Processors.TutorialStep)
}

type Properties = {
    Parent: Fusion.UsedAs<Instance>?,
    [any]: any
}
local Parameters = {
    Offset = 1.5,
    VisibleDistance = 100,
    DetailedDistance = 50
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local npcs = scope:Tagged("NPCOverhead")
    local billboardStates = scope:Billboards()
    local tutorialStep = scope:TutorialStep()

    return scope:ForValues(npcs, function(use, scope: typeof(scope), parent: Instance)
        local adornee = scope:Fallback(scope:ChildOf(parent, "Head"), scope:PropertyOf(parent, "PrimaryPart"))
        local objectText = scope:AttributeOf(parent, "ObjectText")
        local hasText = scope:IsValid(objectText)

        local isVisible = scope:Value(false)
        local isDetailed = scope:Value(false)

        local gui = scope:Computed(function(use, scope: typeof(scope))
            if use(hasText) and use(isVisible) and TutorialHUD.IsRevealed(use(tutorialStep), "NpcLabels") then
                local gradient = scope:Fallback(scope:AttributeOf(parent, "Gradient"), Colors.Gradients.BrightBlue)

                return scope:Block({
                    AnchorPoint = Vector2.new(0.5, 1),
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, 8),

                    [Children] = {
                        scope:New "UIScale" {},

                        Name = scope:StyledBlock({
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 8),

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 32),
                                    PaddingRight = UDim.new(0, 32),
                                    PaddingTop = UDim.new(0, 6),
                                    PaddingBottom = UDim.new(0, 6)
                                },
                                scope:Icon_26px({
                                    Size = UDim2.fromOffset(36, 36),
                                    Icon = Images.Icons_26px.Chat,
                                    ImageGradient = gradient
                                }),
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = objectText,
                                    TextSize = 32
                                })
                            },
                            Styling = {
                                scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundColor3 = Colors.Black,
                                    BackgroundTransparency = 0.25,

                                    [Children] = scope:New "UIGradient" {
                                        Transparency = NumberSequence.new({
                                            NumberSequenceKeypoint.new(0, 1),
                                            NumberSequenceKeypoint.new(0.25, 0),
                                            NumberSequenceKeypoint.new(0.75, 0),
                                            NumberSequenceKeypoint.new(1, 1)
                                        })
                                    }
                                }
                                -- scope:New "Frame" { Size = UDim2.new(1, 0, 0, 3),
                                -- AnchorPoint = Vector2.yAxis, BackgroundTransparency =
                                -- 0.5,

                                --  [Children] = scope:New "UIGradient" { Color =
                                --  gradient, Transparency = NumberSequence.new({
                                --  NumberSequenceKeypoint.new(0, 1),
                                --  NumberSequenceKeypoint.new(0.25, 0),
                                --  NumberSequenceKeypoint.new(0.75, 0),
                                --  NumberSequenceKeypoint.new(1, 1), }), }, }, scope:New
                                --  "Frame" { Size = UDim2.new(1, 0, 0, 3), Position =
                                --  UDim2.fromScale(0, 1), BackgroundTransparency = 0.5,

                                --  [Children] = scope:New "UIGradient" { Color =
                                --  gradient, Transparency = NumberSequence.new({
                                --  NumberSequenceKeypoint.new(0, 1),
                                --  NumberSequenceKeypoint.new(0.25, 0),
                                --  NumberSequenceKeypoint.new(0.75, 0),
                                --  NumberSequenceKeypoint.new(1, 1), }), }, },
                            }
                        }),
                        SubText = scope:ForPairs(
                            table.create(3, true),
                            function(use, scope: typeof(scope), index: number)
                                local attributeIndex = if index == 1 then "" else index
                                local subText = scope:AttributeOf(parent, `SubText{attributeIndex}`)
                                local hasAttribute = scope:IsValid(subText)

                                return index,
                                    scope:Computed(function(use, scope: typeof(scope))
                                        if use(hasAttribute) then
                                            local subIcon = scope:AttributeOf(parent, `SubIcon{attributeIndex}`)
                                            local subGradient = scope:Fallback(
                                                scope:AttributeOf(parent, `SubGradient{attributeIndex}`),
                                                gradient
                                            )
                                            local scrollingGradient = scope:ScrollingGradient({
                                                ColorSequence = subGradient,
                                                Keypoints = 4
                                            })

                                            return scope:StyledBlock({
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                Padding = UDim.new(0, 4),
                                                LayoutOrder = 10,

                                                Content = {
                                                    scope:New "UIPadding" {
                                                        PaddingLeft = UDim.new(0, 8),
                                                        PaddingRight = UDim.new(0, 48),
                                                        PaddingTop = UDim.new(0, 2),
                                                        PaddingBottom = UDim.new(0, 2)
                                                    },
                                                    scope:Icon_26px({
                                                        Icon = scope:Fallback(subIcon, Images.Icons_26px.Sparkle),
                                                        ImageGradient = subGradient
                                                    }),
                                                    scope:StyledTextLabel({
                                                        AutomaticSize = Enum.AutomaticSize.XY,
                                                        Text = subText,
                                                        TextSize = 22,
                                                        FontFace = Font.fromName(
                                                            "Montserrat",
                                                            Enum.FontWeight.ExtraBold
                                                        )
                                                    })
                                                },
                                                Styling = {
                                                    scope:New "Frame" {
                                                        Size = UDim2.new(1, 4, 1, 4),
                                                        Position = UDim2.fromOffset(-2, -2),
                                                        BackgroundColor3 = Colors.Black,
                                                        BackgroundTransparency = 0.75,

                                                        [Children] = {
                                                            scope:New "UICorner" {
                                                                CornerRadius = UDim.new(0, 8)
                                                            },
                                                            scope:New "UIGradient" {
                                                                Transparency = NumberSequence.new({
                                                                    NumberSequenceKeypoint.new(0, 0),
                                                                    NumberSequenceKeypoint.new(0.75, 0),
                                                                    NumberSequenceKeypoint.new(1, 1)
                                                                })
                                                            }
                                                        }
                                                    },
                                                    scope:New "Frame" {
                                                        Size = UDim2.fromScale(1, 1),
                                                        BackgroundTransparency = 0.25,

                                                        [Children] = {
                                                            scope:New "UICorner" {
                                                                CornerRadius = UDim.new(0, 6)
                                                            },
                                                            scope:New "UIGradient" {
                                                                Color = subGradient,
                                                                Transparency = NumberSequence.new({
                                                                    NumberSequenceKeypoint.new(0, 0),
                                                                    NumberSequenceKeypoint.new(0.75, 0),
                                                                    NumberSequenceKeypoint.new(1, 1)
                                                                })
                                                            }
                                                        }
                                                    },
                                                    scope:New "Frame" {
                                                        Size = UDim2.new(1, -6, 1, -6),
                                                        Position = UDim2.fromOffset(3, 3),
                                                        BackgroundColor3 = Colors.Black,
                                                        BackgroundTransparency = 0.75,

                                                        [Children] = {
                                                            scope:New "UICorner" {
                                                                CornerRadius = UDim.new(0, 4)
                                                            },
                                                            scope:New "UIGradient" {
                                                                Transparency = NumberSequence.new({
                                                                    NumberSequenceKeypoint.new(0, 0),
                                                                    NumberSequenceKeypoint.new(0.75, 0),
                                                                    NumberSequenceKeypoint.new(1, 1)
                                                                })
                                                            }
                                                        }
                                                    }
                                                },
                                                [Children] = scope:New "UIPadding" {
                                                    PaddingLeft = UDim.new(0, 32 + (index * 16))
                                                }
                                            })
                                        end
                                    end)
                            end
                        )
                    }
                })
            end
        end)

        billboardStates[adornee] = {
            Gui = gui,
            Visible = isVisible,
            Detailed = isDetailed,
            ScaleFactor = 0.5,
            Offset = Vector3.new(0, Parameters.Offset, 0),
            MaxVisibleDistance = Parameters.VisibleDistance,
            MaxDetailedDistance = Parameters.DetailedDistance
        }

        table.insert(scope, function()
            billboardStates[adornee] = nil
        end)
        return gui
    end)
end
