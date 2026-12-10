local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local UpdateLogProcessor = require(Package.Components.Processors.UpdateLog)
local VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller)
local Components = {
    Offset = require(Package.Components.Base.Offset),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    LogoVector = require(Package.Components.Decals.LogoVector),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Shine = require(Package.Components.Effects.Shine)
}
type Properties = {
    Layout: VirtualMapScroller.Layout,
    LogStates: UpdateLogProcessor.State,
    [any]: any
}

return function(props: Properties)
    return {
        ItemHeight = 472,
        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
            local scope = innerScope(scope, Fusion, State, Components)

            local _layoutItem = scope:KeyOf(props.Layout, index)
            local logStates = props.LogStates
            local summaryLength = scope:Length(logStates.Summary)

            -- Styling
            local intro = scope:Intro(8)
            local gradient = logStates.Gradient

            return scope:StyledBlock({
                Size = UDim2.new(1, 0, 0, 472),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 12),

                Content = {
                    Logo = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingTop = scope:Lerp(UDim.new(0, 32), UDim.new(0, 80), intro)
                            },
                            scope:LogoVector({
                                Size = scope:Lerp(UDim2.fromOffset(480, 480), UDim2.fromOffset(560, 560), intro),
                                ImageGradient = gradient
                            })
                        }
                    }),
                    Header = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, -4),
                        LayoutOrder = 10,

                        [Children] = {
                            Name = scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = logStates.DisplayName,
                                TextSize = 48,
                                TextGradient = scope:Output(Utils.overlay, gradient, Colors.White, 0.5),
                                GradientRotation = 90
                            }),
                            Label = scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Output(string.format, "Update %g Patch Notes", logStates.Update),
                                TextSize = 24,
                                TextTransparency = 0.25,
                                GradientRotation = 90,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                LayoutOrder = 10
                            })
                        }
                    }),
                    Summary = scope:BlackBlock({
                        Size = UDim2.new(1, -120, 0, 160),
                        AutomaticSize = Enum.AutomaticSize.None,
                        BackgroundTransparency = 0.75,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Wraps = true,
                        LayoutOrder = 20,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            scope:ForPairs(
                                scope:StableKeys(logStates.Summary),
                                function(use, scope: typeof(scope), index: number)
                                    local text = scope:KeyOf(logStates.Summary, index)
                                    local isLast = scope:IsEqual(summaryLength, index)

                                    return index,
                                        {
                                            scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = scope:Output(string.format, "  %s  ", text),
                                                TextSize = 26,
                                                LayoutOrder = index * 10
                                            }),
                                            scope:Computed(function(use, scope: typeof(scope))
                                                if not use(isLast) then
                                                    return scope:Icon_26px({
                                                        Icon = Images.Icons_26px.Sparkles,
                                                        MirrorXAxis = index % 2 == 0,
                                                        MirrorYAxis = index % 3 == 0,
                                                        LayoutOrder = index * 10 + 1,

                                                        [Children] = scope:New "UIGradient" {
                                                            Color = gradient,
                                                            Rotation = 90
                                                        }
                                                    })
                                                end
                                            end)
                                        }
                                end
                            )
                        }
                    })
                },
                Styling = {
                    scope:ForPairs({ 1, 2 }, function(use, scope: typeof(scope), index: number)
                        local unitName = scope:KeyOf(logStates.SortedUnits, index)
                        local hasUnit = scope:IsValid(unitName)

                        return index,
                            scope:Computed(function(use, scope: typeof(scope))
                                if use(hasUnit) then
                                    local unitStates = scope:UnitProcessor({
                                        Asset = unitName
                                    })

                                    return scope:ModelDisplay({
                                        Size = UDim2.fromOffset(640, 640),
                                        Position = scope:Switch(index)({
                                            [1] = UDim2.fromScale(0, 0),
                                            [2] = UDim2.fromScale(1, 0)
                                        }),
                                        AnchorPoint = scope:Switch(index)({
                                            [1] = Vector2.zero,
                                            [2] = Vector2.xAxis
                                        }),
                                        Model = unitStates.Model,
                                        ModelOffset = unitStates.ViewportOffset,
                                        ImageTransparency = scope:Lerp(1, 0.5, intro),
                                        ShadowTransparency = scope:Lerp(1, 0, intro),
                                        CameraDistance = scope:Lerp(10, 12, intro),
                                        CameraRotation = scope:Lerp(
                                            scope:Switch(index)({ 0.5, -0.5 }),
                                            scope:Switch(index)({ -0.5, 0.5 }),
                                            intro
                                        ),
                                        CameraOffset = scope:Lerp(
                                            scope:Switch(index)({
                                                Vector3.new(-1.25, -0.5, 0),
                                                Vector3.new(1.25, -0.5, 0)
                                            }),
                                            scope:Switch(index)({
                                                Vector3.new(-2.25, -0.5, 0),
                                                Vector3.new(2.25, -0.5, 0)
                                            }),
                                            intro
                                        ),
                                        GradientTransparency = NumberSequence.new({
                                            NumberSequenceKeypoint.new(0, 0),
                                            NumberSequenceKeypoint.new(0.8, 1),
                                            NumberSequenceKeypoint.new(1, 1)
                                        })
                                    })
                                end
                            end)
                    end)
                }
            })
        end
    }
end
